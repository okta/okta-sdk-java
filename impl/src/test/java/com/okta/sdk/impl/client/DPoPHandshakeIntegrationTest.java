/*
 * Copyright 2026-Present Okta, Inc.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
package com.okta.sdk.impl.client;

import com.okta.sdk.client.AuthorizationMode;
import com.okta.sdk.impl.io.DefaultResourceFactory;
import com.okta.sdk.impl.io.Resource;
import com.okta.sdk.impl.io.ResourceFactory;
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import org.testng.annotations.AfterMethod;
import org.testng.annotations.BeforeMethod;
import org.testng.annotations.Test;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.security.KeyPairGenerator;
import java.security.PrivateKey;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import java.util.Set;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.function.Function;

import static org.mockito.Mockito.mock;
import static org.testng.Assert.assertEquals;
import static org.testng.Assert.assertTrue;
import static org.testng.Assert.fail;

/**
 * Runs the real client (DefaultClientBuilder, ApiClient, DPoPInterceptor, token retriever) against a local stub of
 * an Okta token endpoint that requires DPoP. Unit tests of the interceptor alone cannot catch regressions in how
 * the handshake travels through ApiClient.
 */
public class DPoPHandshakeIntegrationTest {

    // 1 initial request + AccessTokenRetrieverServiceImpl.MAX_DPOP_HANDSHAKE_RETRIES (5) retries, plus margin
    private static final int MAX_EXPECTED_TOKEN_REQUESTS = 8;

    private HttpServer server;
    private volatile Function<String, Response> tokenEndpoint;
    private final List<String> requestLog = new CopyOnWriteArrayList<>();

    private static class Response {
        final int status;
        final String body;
        final String nonceHeader;

        Response(int status, String body, String nonceHeader) {
            this.status = status;
            this.body = body;
            this.nonceHeader = nonceHeader;
        }
    }

    @BeforeMethod
    public void startServer() throws Exception {
        requestLog.clear(); // TestNG shares one instance across test methods
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/oauth2/v1/token", this::handle);
        server.start();
    }

    @AfterMethod(alwaysRun = true)
    public void stopServer() {
        server.stop(0);
    }

    private void handle(HttpExchange exchange) throws IOException {
        String proof = exchange.getRequestHeaders().getFirst("DPoP");
        String nonceInProof = proof == null ? null : nonceOf(proof);
        requestLog.add(proof == null ? "no-proof" : "proof(nonce=" + nonceInProof + ")");

        Response response = tokenEndpoint.apply(proof == null ? "NO_PROOF" : String.valueOf(nonceInProof));
        byte[] body = response.body.getBytes(StandardCharsets.UTF_8);
        exchange.getResponseHeaders().add("Content-Type", "application/json");
        if (response.nonceHeader != null) {
            exchange.getResponseHeaders().add("dpop-nonce", response.nonceHeader);
        }
        exchange.sendResponseHeaders(response.status, body.length);
        try (OutputStream out = exchange.getResponseBody()) {
            out.write(body);
        }
    }

    private static String nonceOf(String jwt) {
        String[] parts = jwt.split("\\.");
        String payload = new String(Base64.getUrlDecoder().decode(parts[1]), StandardCharsets.UTF_8);
        int i = payload.indexOf("\"nonce\":\"");
        if (i < 0) {
            return null;
        }
        int start = i + "\"nonce\":\"".length();
        return payload.substring(start, payload.indexOf('"', start));
    }

    private static Response invalidProof() {
        return new Response(400, "{\"error\":\"invalid_dpop_proof\",\"error_description\":\"missing\"}", null);
    }

    private static Response useNonce(String nonce) {
        return new Response(400, "{\"error\":\"use_dpop_nonce\",\"error_description\":\"nonce\"}", nonce);
    }

    private static Response ok() {
        return new Response(200, "{\"token_type\":\"DPoP\",\"expires_in\":3600,\"access_token\":\"at\","
            + "\"scope\":\"okta.groups.read\"}", null);
    }

    private void buildClient() throws Exception {
        // Set here, not in @BeforeMethod: DefaultClientBuilderTest's RestoreSystemProperties listener is
        // suite-wide and resets system properties around every test method.
        System.setProperty("okta.testing.disableHttpsCheck", "true");
        KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
        generator.initialize(2048);
        PrivateKey key = generator.generateKeyPair().getPrivate();
        new DefaultClientBuilder(noYamlResourceFactory())
            .setOrgUrl("http://127.0.0.1:" + server.getAddress().getPort())
            .setAuthorizationMode(AuthorizationMode.PRIVATE_KEY)
            .setClientId("client-id")
            .setScopes(Set.of("okta.groups.read"))
            .setPrivateKey(key)
            .build();
    }

    /** The test okta.yaml configures a proxy, which must not be used for the local stub. */
    private static ResourceFactory noYamlResourceFactory() {
        ResourceFactory real = new DefaultResourceFactory();
        return location -> {
            if (location.endsWith("/.okta/okta.yaml") || location.equals("classpath:okta.yaml")) {
                return mock(Resource.class);
            }
            return real.createResource(location);
        };
    }

    /** #1721: the startup handshake must complete: invalid_dpop_proof -> use_dpop_nonce -> 200. */
    @Test
    public void startupHandshakeCompletes() throws Exception {
        tokenEndpoint = nonce -> {
            if (nonce.equals("NO_PROOF")) {
                return invalidProof();
            }
            return nonce.equals("null") ? useNonce("n1") : ok();
        };

        buildClient();

        assertEquals(requestLog.size(), 3, requestLog.toString());
    }

    /** #1721 (nonce rotated early): a new nonce from the server is used for the retry instead of failing. */
    @Test
    public void nonceRotatedDuringHandshakeIsAccepted() throws Exception {
        tokenEndpoint = nonce -> {
            switch (nonce) {
                case "NO_PROOF":
                    return invalidProof();
                case "null":
                    return useNonce("n1");
                case "n1":
                    return useNonce("n2");
                default:
                    return ok();
            }
        };

        buildClient();

        assertEquals(requestLog.size(), 4, requestLog.toString());
    }

    /** A server that keeps rotating the nonce must not make the client loop forever. */
    @Test
    public void endlessNonceRotationIsBounded() throws Exception {
        List<String> nonces = new ArrayList<>();
        tokenEndpoint = nonce -> {
            if (nonce.equals("NO_PROOF")) {
                return invalidProof();
            }
            String next = "n" + nonces.size();
            nonces.add(next);
            return useNonce(next);
        };

        try {
            buildClient();
            fail("expected the handshake to be abandoned");
        } catch (Exception e) {
            assertTrue(requestLog.size() <= MAX_EXPECTED_TOKEN_REQUESTS,
                "too many token requests: " + requestLog);
        }
    }

    /** The server rejecting the nonce it was just given is not recoverable and must fail fast. */
    @Test
    public void rejectedNonceFailsFast() throws Exception {
        tokenEndpoint = nonce -> nonce.equals("NO_PROOF") ? invalidProof() : useNonce("same");

        try {
            buildClient();
            fail("expected the handshake to fail");
        } catch (Exception e) {
            // proof without nonce -> "same", proof with "same" -> "same" again => stop
            assertEquals(requestLog.size(), 3, requestLog.toString());
        }
    }
}

/*
 * Copyright 2024-Present Okta, Inc.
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
package com.okta.sdk.impl.oauth2;

import java.io.IOException;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.PrivateKey;
import java.security.PublicKey;
import java.time.Instant;
import java.util.Date;
import java.util.UUID;

import org.apache.commons.lang3.StringUtils;
import org.apache.hc.client5.http.classic.ExecChain;
import org.apache.hc.client5.http.classic.ExecChainHandler;
import org.apache.hc.core5.http.ClassicHttpRequest;
import org.apache.hc.core5.http.ClassicHttpResponse;
import org.apache.hc.core5.http.Header;
import org.apache.hc.core5.http.HttpEntity;
import org.apache.hc.core5.http.HttpException;
import org.apache.hc.core5.http.HttpRequest;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import static com.okta.sdk.impl.oauth2.AccessTokenRetrieverServiceImpl.TOKEN_URI;

import io.jsonwebtoken.JwtBuilder;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Encoders;
import io.jsonwebtoken.security.Jwks;
import io.jsonwebtoken.security.PrivateJwk;

/**
 * Interceptor that handle DPoP handshake during auth and adds DPoP header to regular requests.
 * It is always enabled, but is only active when a DPoP error is received during auth.
 *
 * @see <a href="https://developer.okta.com/docs/guides/dpop/oktaresourceserver/main/">documentation</a>
 */
public class DPoPInterceptor implements ExecChainHandler {

    private static final Logger log = LoggerFactory.getLogger(DPoPInterceptor.class);

    private static final ObjectMapper OBJECT_MAPPER = new ObjectMapper();
    private static final String DPOP_HEADER = "DPoP";
    //nonce is valid for 24 hours, but can only refresh it when doing a token request => start refreshing after 22 hours
    private static final int NONCE_VALID_SECONDS = 60 * 60 * 22;
    //MessageDigest is not thread-safe, need one per thread
    private static final ThreadLocal<MessageDigest> SHA256 = ThreadLocal.withInitial(() -> {
        try {
            return MessageDigest.getInstance("SHA-256");
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException(e);
        }
    });

    //if null, means dpop is not enabled yet
    private PrivateJwk<PrivateKey, PublicKey, ?> jwk;
    private String nonce;
    private Instant nonceValidUntil;

    @Override
    public ClassicHttpResponse execute(ClassicHttpRequest request, ExecChain.Scope scope, ExecChain execChain)
        throws IOException, HttpException {
        boolean tokenRequest = request.getRequestUri().equals(TOKEN_URI);
        
        // The nonce is only ever sent in token request proofs, so an expired nonce only matters there.
        // Drop it and let the server hand out a fresh one (use_dpop_nonce) on the next token request.
        if (tokenRequest && nonce != null && nonceValidUntil.isBefore(Instant.now())) {
            log.debug("DPoP nonce expired on token request, will refresh it");
            nonce = null;
            nonceValidUntil = null;
        }

        if (jwk != null) {
            processRequest(request, tokenRequest);
        }
        ClassicHttpResponse response = execChain.proceed(request, scope);
        if (tokenRequest) {
            if (response.getCode() == 200) {
                if (nonce != null) {
                    log.info("DPoP handshake successful");
                }
                // RFC 9449 section 8: the server may supply a fresh nonce on any response
                Header nonceHeader = response.getFirstHeader("dpop-nonce");
                if (jwk != null && nonceHeader != null && StringUtils.isNotBlank(nonceHeader.getValue())) {
                    updateNonce(nonceHeader.getValue());
                }
            }
            if (response.getCode() == 400) {
                // a 400 without a body must not mask the handshake outcome with an NPE
                JsonNode errorBody;
                try (HttpEntity entity = response.getEntity()) {
                    errorBody = entity != null
                        ? OBJECT_MAPPER.readTree(entity.getContent())
                        : OBJECT_MAPPER.createObjectNode();
                }
                Header nonceHeader = response.getFirstHeader("dpop-nonce");
                DPopHandshakeState handshakeState = handleHandshakeResponse(errorBody.get("error"), nonceHeader);
                throw new DPoPHandshakeException(handshakeState, OBJECT_MAPPER.writeValueAsString(errorBody));
            }
        }
        return response;
    }

    private void processRequest(HttpRequest request, boolean tokenRequest) {
        JwtBuilder builder = Jwts.builder()
            .header()
            .type("dpop+jwt")
            .jwk(jwk.toPublicJwk())
            .and()
            .claim("htm", request.getMethod())
            .claim("htu", getUriWithoutQueryString(request))
            .claim("jti", UUID.randomUUID().toString())
            .issuedAt(new Date());
        Header authorization = request.getFirstHeader("Authorization");
        if (authorization != null) {
            //already authenticated, need to replace Authorization header prefix and set ath claim
            //the DPoP prefix might already be set if the request is retried
            String token = StringUtils.substringAfter(authorization.getValue(), " ");
            request.setHeader("Authorization", DPOP_HEADER + " " + token);
            byte[] ath = SHA256.get().digest(token.getBytes(StandardCharsets.US_ASCII));
            builder.claim("ath", Encoders.BASE64URL.encode(ath));
        } else if (tokenRequest && nonce != null) {
            //still in handshake, need to set nonce
            builder.claim("nonce", nonce);
        }
        request.addHeader(DPOP_HEADER, builder.signWith(jwk.toKeyPair().getPrivate()).compact());
    }

    private String getUriWithoutQueryString(HttpRequest request) {
        try {
            String urlWithoutQueryString = StringUtils.substringBefore(request.getUri().toString(), "?");
            return URLDecoder.decode(urlWithoutQueryString, StandardCharsets.UTF_8.name())
                .replace("%", "%25") //must be replaced first
                .replace(" ", "%20")
                .replace("\"", "%22")
                .replace("#", "%23");
        } catch (Exception e) {
            throw new RuntimeException(e);
        }
    }

    private void updateNonce(String newNonce) {
        this.nonce = newNonce;
        this.nonceValidUntil = Instant.now().plusSeconds(NONCE_VALID_SECONDS);
    }

    private DPopHandshakeState handleHandshakeResponse(JsonNode errorField, Header nonceHeader) {
        if (errorField != null && errorField.isTextual()) {
            switch (errorField.textValue()) {
                case "invalid_dpop_proof": {
                    if (jwk != null) {
                        return DPopHandshakeState.REPEATED_INVALID_DPOP_PROOF;
                    }
                    log.info("DPoP detected, beginning handshake");
                    this.jwk = Jwks.builder().keyPair(Jwts.SIG.ES256.keyPair().build()).build();
                    return DPopHandshakeState.FIRST_INVALID_DPOP_PROOF;
                }
                case "use_dpop_nonce": {
                    if (nonceHeader == null || StringUtils.isBlank(nonceHeader.getValue())) {
                        return DPopHandshakeState.MISSING_DPOP_NONCE_HEADER;
                    }
                    if (nonce != null) {
                        if (nonce.equals(nonceHeader.getValue())) {
                            //the server rejected the nonce we just sent, retrying would not help
                            return DPopHandshakeState.REPEATED_USE_DPOP_NONCE;
                        }
                        log.info("DPoP nonce rotated by the server, retrying with the new nonce");
                        updateNonce(nonceHeader.getValue());
                        return DPopHandshakeState.ROTATED_USE_DPOP_NONCE;
                    }
                    log.info("DPoP nonce obtained, finalizing handshake");
                    updateNonce(nonceHeader.getValue());
                    return DPopHandshakeState.FIRST_USE_DPOP_NONCE;
                }
                default:
                    return DPopHandshakeState.UNEXPECTED_STATE;
            }
        }
        return DPopHandshakeState.UNEXPECTED_STATE;
    }

}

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
package com.okta.sdk.resource.client;

import com.okta.sdk.cache.Cache;
import com.okta.sdk.cache.CacheManager;
import org.apache.hc.client5.http.classic.methods.HttpGet;
import org.apache.hc.client5.http.impl.classic.CloseableHttpClient;
import org.apache.hc.client5.http.impl.classic.CloseableHttpResponse;
import org.apache.hc.client5.http.protocol.HttpClientContext;
import org.apache.hc.core5.http.ClassicHttpRequest;
import org.apache.hc.core5.http.HttpHost;
import org.apache.hc.core5.http.io.entity.EntityUtils;
import org.apache.hc.core5.http.protocol.HttpContext;
import org.apache.hc.core5.io.CloseMode;
import org.testng.annotations.Test;

import java.io.IOException;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;

import static org.testng.Assert.assertSame;
import static org.testng.Assert.assertTrue;
import static org.testng.Assert.fail;

/**
 * The DPoP handshake works by throwing a RuntimeException (DPoPHandshakeException) from the HTTP client's
 * interceptor chain up to the token retriever. {@code ApiClient} must not wrap it in an IOException.
 */
public class ApiClientExceptionPropagationTest {

    private static final CacheManager NOOP_CACHE_MANAGER = new CacheManager() {
        @Override
        public <K, V> Cache<K, V> getCache(String name) {
            return new Cache<K, V>() {
                @Override
                public V get(K key) {
                    return null;
                }

                @Override
                public V put(K key, V value) {
                    return null;
                }

                @Override
                public V remove(K key) {
                    return null;
                }
            };
        }
    };

    private static class FailingHttpClient extends CloseableHttpClient {
        private final Exception toThrow;

        FailingHttpClient(Exception toThrow) {
            this.toThrow = toThrow;
        }

        @Override
        protected CloseableHttpResponse doExecute(HttpHost target, ClassicHttpRequest request, HttpContext context)
            throws IOException {
            if (toThrow instanceof IOException) {
                throw (IOException) toThrow;
            }
            throw (RuntimeException) toThrow;
        }

        @Override
        public void close(CloseMode closeMode) {
        }

        @Override
        public void close() {
        }
    }

    private static Throwable executeAndGetFailure(Exception toThrow) throws Exception {
        ApiClient apiClient = new ApiClient(new FailingHttpClient(toThrow), NOOP_CACHE_MANAGER);
        Method method = ApiClient.class.getDeclaredMethod(
            "executeWithDPoPRetry", ClassicHttpRequest.class, HttpClientContext.class);
        method.setAccessible(true);
        try {
            CloseableHttpResponse response = (CloseableHttpResponse) method.invoke(
                apiClient, new HttpGet("http://localhost/test"), HttpClientContext.create());
            EntityUtils.consumeQuietly(response.getEntity());
            fail("expected an exception");
            return null;
        } catch (InvocationTargetException e) {
            return e.getCause();
        }
    }

    @Test
    public void runtimeExceptionPropagatesUnchanged() throws Exception {
        RuntimeException handshake = new IllegalStateException("simulated DPoPHandshakeException");
        assertSame(executeAndGetFailure(handshake), handshake);
    }

    @Test
    public void ioExceptionPropagatesUnchanged() throws Exception {
        IOException io = new IOException("boom");
        Throwable thrown = executeAndGetFailure(io);
        assertSame(thrown, io);
        assertTrue(thrown instanceof IOException);
    }
}

/*
 * Copyright 2023-Present Okta, Inc.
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
package com.okta.sdk.impl.oauth2

import com.okta.sdk.cache.CacheManager
import com.okta.sdk.impl.config.ClientConfiguration
import org.apache.hc.client5.http.impl.classic.CloseableHttpClient
import com.okta.sdk.resource.client.ApiClient
import com.okta.sdk.resource.client.auth.ApiKeyAuth
import org.testng.annotations.Test

import static org.mockito.Mockito.*
import static org.testng.Assert.*

class Oauth2ClientCredentialsTest {

    @Test
    void testAutoRefreshToken() {
        def accessTokenRetrieverService = mock(AccessTokenRetrieverServiceImpl)

        OAuth2AccessToken oAuth2AccessToken = new OAuth2AccessToken()
        oAuth2AccessToken.setAccessToken("accessToken")
        oAuth2AccessToken.setExpiresIn(301)
        when(accessTokenRetrieverService.getOAuth2AccessToken()).then { oAuth2AccessToken }

        def credentials = new OAuth2ClientCredentials(accessTokenRetrieverService)
        assertNull(credentials.getCredentials())
        //token must be initialized manually once
        credentials.refreshOAuth2AccessToken()
        assertEquals(credentials.getCredentials().accessToken, "accessToken")
        verify(accessTokenRetrieverService).getOAuth2AccessToken()
        clearInvocations(accessTokenRetrieverService)

        //change then token value
        OAuth2AccessToken newOAuth2AccessToken = new OAuth2AccessToken()
        newOAuth2AccessToken.setAccessToken("newAccessToken")
        newOAuth2AccessToken.setExpiresIn(2)
        when(accessTokenRetrieverService.getOAuth2AccessToken()).then { newOAuth2AccessToken }

        //previous token not expired yet, token should not be refreshed
        credentials.applyToParams(new ArrayList<>(), new HashMap<>(), new HashMap<>())
        assertEquals(credentials.getCredentials().accessToken, "accessToken")
        verify(accessTokenRetrieverService, never()).getOAuth2AccessToken()
        clearInvocations(accessTokenRetrieverService)

        //let token expiration go below 5 minutes
        Thread.sleep(2000)

        //token is expired, it should get a new one with the new value
        credentials.applyToParams(new ArrayList<>(), new HashMap<>(), new HashMap<>())
        assertEquals(credentials.getCredentials().accessToken, "newAccessToken")
        verify(accessTokenRetrieverService).getOAuth2AccessToken()
    }

    @Test
    void testReplaceAuthentication() {
        def apiClient = new ApiClient(mock(CloseableHttpClient), mock(CacheManager))
        def accessTokenRetrieverService = new AccessTokenRetrieverServiceImpl(mock(ClientConfiguration), apiClient)
        def credentials = new OAuth2ClientCredentials(accessTokenRetrieverService)
        apiClient.replaceAuthentication("oauth2", credentials)
        apiClient.setAccessToken("accessToken")
        assertEquals(credentials.getAccessToken(), "accessToken")
    }

    @Test
    void testReplaceAuthentication2WrongName() {
        def apiClient = new ApiClient(mock(CloseableHttpClient), mock(CacheManager))
        def credentials = new OAuth2ClientCredentials(mock(AccessTokenRetrieverServiceImpl))
        def exception = expectThrows(RuntimeException.class) {
            apiClient.replaceAuthentication("oauth", credentials)
        }
        assertTrue(exception.message == "oauth authentication not configured!")
    }

    @Test
    void testReplaceAuthenticationWrongType() {
        def apiClient = new ApiClient(mock(CloseableHttpClient), mock(CacheManager))
        def exception = expectThrows(RuntimeException.class) {
            apiClient.replaceAuthentication("oauth2", new ApiKeyAuth("", ""))
        }
        assertTrue(exception.message.contains("ApiKeyAuth cannot replace authentication oauth2"))
    }


    @Test
    void testFailedRefreshIsSurfacedAndRetriedOnNextCall() {
        def accessTokenRetrieverService = mock(AccessTokenRetrieverServiceImpl)
        def failure = new OAuth2TokenRetrieverException("refresh failed", new IOException("boom"))
        when(accessTokenRetrieverService.getOAuth2AccessToken()).thenThrow(failure)

        def credentials = new OAuth2ClientCredentials(accessTokenRetrieverService)
        credentials.setAccessToken(null)

        // the real cause must reach the caller instead of an unauthenticated request
        def thrown = expectThrows(OAuth2TokenRetrieverException.class) {
            credentials.applyToParams(new ArrayList<>(), new HashMap<>(), new HashMap<>())
        }
        assertSame(thrown, failure)

        // state is left clean, so the next call attempts another refresh
        OAuth2AccessToken token = new OAuth2AccessToken()
        token.setAccessToken("accessToken")
        token.setExpiresIn(3600)
        doReturn(token).when(accessTokenRetrieverService).getOAuth2AccessToken()
        credentials.applyToParams(new ArrayList<>(), new HashMap<>(), new HashMap<>())
        assertEquals(credentials.getCredentials().accessToken, "accessToken")
    }

}

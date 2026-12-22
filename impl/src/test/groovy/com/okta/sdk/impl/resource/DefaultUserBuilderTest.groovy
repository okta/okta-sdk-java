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
package com.okta.sdk.impl.resource

import com.okta.sdk.resource.api.UserApi
import com.okta.sdk.resource.model.AuthenticationProvider
import com.okta.sdk.resource.model.AuthenticationProviderType
import com.okta.sdk.resource.model.AuthenticationProviderTypeWritable
import com.okta.sdk.resource.model.CreateUserRequest
import org.mockito.ArgumentCaptor
import org.testng.annotations.Test

import static org.mockito.ArgumentMatchers.any
import static org.mockito.ArgumentMatchers.eq
import static org.mockito.Mockito.mock
import static org.mockito.Mockito.verify
import static org.testng.Assert.assertEquals

/**
 * @since 14.1.0
 */
class DefaultUserBuilderTest {

    var userBuilder = new DefaultUserBuilder()

    @Test
    void testSetBcryptPasswordHash() {
        userBuilder.setBcryptPasswordHash("\$2a\$10\$Ro0CUfOqk6cXEKf3dyaM7OhSCvnwM9s4wIX9JeLapehKK5YdLxKcm")

        assertEquals(4, (int) userBuilder.passwordHashProperties.size())
        assertEquals(userBuilder.passwordHashProperties.salt, "Ro0CUfOqk6cXEKf3dyaM7O")
        assertEquals(10, (int) userBuilder.passwordHashProperties.workFactor)
        assertEquals(userBuilder.passwordHashProperties.value, "hSCvnwM9s4wIX9JeLapehKK5YdLxKcm")
        assertEquals(userBuilder.passwordHashProperties.algorithm, "BCRYPT")
    }

    @Test
    void testProviderTypeAndNameAreSentOnCreate() {
        UserApi userApi = mock(UserApi)

        userBuilder
            .setEmail("joe@example.com")
            .setLogin("joe@example.com")
            .setProvider(new AuthenticationProvider().type(AuthenticationProviderType.FEDERATION))
            .buildAndCreate(userApi)

        def captor = ArgumentCaptor.forClass(CreateUserRequest)
        verify(userApi).createUser(captor.capture(), any(), eq(true), any())

        def provider = captor.value.credentials.provider
        assertEquals(provider.type, AuthenticationProviderTypeWritable.FEDERATION)
        assertEquals(provider.name, "FEDERATION")
    }

    @Test
    void testExplicitProviderNameIsSentOnCreate() {
        UserApi userApi = mock(UserApi)

        userBuilder
            .setEmail("joe@example.com")
            .setLogin("joe@example.com")
            .setProvider(AuthenticationProviderType.SOCIAL, "GOOGLE")
            .buildAndCreate(userApi)

        def captor = ArgumentCaptor.forClass(CreateUserRequest)
        verify(userApi).createUser(captor.capture(), any(), eq(true), any())

        def provider = captor.value.credentials.provider
        assertEquals(provider.type, AuthenticationProviderTypeWritable.SOCIAL)
        assertEquals(provider.name, "GOOGLE")
    }
}

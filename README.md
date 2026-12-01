[<img src="https://www.okta.com/sites/default/files/Dev_Logo-01_Large-thumbnail.png" align="right" width="256px"/>](https://devforum.okta.com/)
[![Maven Central](https://img.shields.io/maven-central/v/com.okta.sdk/okta-sdk-api.svg)](https://search.maven.org/#search%7Cga%7C1%7Cg%3A%22com.okta.sdk%22%20a%3A%22okta-sdk-api%22)
[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)
[![Support](https://img.shields.io/badge/support-Developer%20Forum-blue.svg)][devforum]
[![API Reference](https://img.shields.io/badge/docs-reference-lightgrey.svg)][javadocs]

# Okta Java Management SDK

* [Release status](#release-status)
* [Need help?](#need-help)
* [Getting started](#getting-started)
* [Usage guide](#usage-guide)
    * [Thread safety considerations](#thread-safety-considerations)
* [Spring Support](#spring-support)
* [Configuration reference](#configuration-reference)
* [WireMock Integration Testing](#wiremock-integration-testing)
* [Building the SDK](#building-the-sdk)
* [Contributing](#contributing)

<a href="https://foojay.io/today/works-with-openjdk">
   <img align="right" 
        src="https://github.com/foojayio/badges/raw/main/works_with_openjdk/Works-with-OpenJDK.png"   
        width="100">
</a>

This repository contains the Okta management SDK for Java. This SDK can be used in your server-side code to interact with the Okta management API and:
 
* Create and update users with the [Users API](https://developer.okta.com/docs/api/resources/users)
* Add security factors to users with the [Factors API](https://developer.okta.com/docs/api/resources/factors)
* Manage groups with the [Groups API](https://developer.okta.com/docs/api/resources/groups)
* Manage applications with the [Apps API](https://developer.okta.com/docs/api/resources/apps)
* Manage logs with the [Logs API](https://developer.okta.com/docs/api/resources/system_log)
* Manage sessions with the [Sessions API](https://developer.okta.com/docs/api/resources/sessions)
* Manage templates with the [Custom Templates API](https://developer.okta.com/docs/reference/api/templates/)
* Manage identity providers with the [Identity Providers API](https://developer.okta.com/docs/reference/api/idps/)
* Manage authorization servers with the [Authorization Servers API](https://developer.okta.com/docs/reference/api/authorization-servers/)
* Manage event hooks with the [Event Hooks Management API](https://developer.okta.com/docs/reference/api/event-hooks/)
* Manage inline hooks with the [Inline Hooks Management API](https://developer.okta.com/docs/reference/api/inline-hooks/).
* Manage features with the [Features API](https://developer.okta.com/docs/reference/api/features/).
* Manage linked objects with the [Linked Objects API](https://developer.okta.com/docs/reference/api/linked-objects/).
* Manage trusted origins with the [Trusted Origins API](https://developer.okta.com/docs/reference/api/trusted-origins/).
* Manage user types with the [User Types API](https://developer.okta.com/docs/reference/api/user-types/).
* Manage custom domains with the [Domains API](https://developer.okta.com/docs/reference/api/domains/).
* Manage network zones with the [Zones API](https://developer.okta.com/docs/reference/api/zones/).
* Manage user risk levels with the [User Risk API](https://developer.okta.com/docs/api/openapi/okta-management/management/tag/UserRisk/)
* Manage user classification with the [User Classification API](https://developer.okta.com/docs/api/openapi/okta-management/management/tag/UserClassification/)
* Manage authenticator enrollments with the [User Authenticator Enrollments API](https://developer.okta.com/docs/api/openapi/okta-management/management/tag/UserAuthenticatorEnrollments/)
* Manage group owners with the [Group Owner API](https://developer.okta.com/docs/api/openapi/okta-management/management/tag/GroupOwner/)
* Manage bot protection with the [Bot Protection API](https://developer.okta.com/docs/api/openapi/okta-management/management/tag/BotProtection/)
* Manage custom telephony providers with the [Custom Telephony Provider API](https://developer.okta.com/docs/api/openapi/okta-management/management/tag/CustomTelephonyProvider/)
* Manage Okta-managed user accounts with the [Okta Managed User Account API](https://developer.okta.com/docs/api/openapi/okta-management/management/tag/OktaManagedUserAccount/)
* Much more!

We also publish these libraries for Java:

* [Spring Boot Integration](https://github.com/okta/okta-spring-boot/)
* [Okta JWT Verifier for Java](https://github.com/okta/okta-jwt-verifier-java)
* [Authentication SDK](https://github.com/okta/okta-auth-java)

You can learn more on the [Okta + Java][lang-landing] page in our documentation.

## Release status

This library uses semantic versioning and follows Okta's [library version policy](https://developer.okta.com/code/library-versions/).

:heavy_check_mark: The latest stable major version series is: 26.x.x

| Version                                                     | Status                                                                                                                                   |
|-------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------|
| 0.0.x, 1.x, 2.x.x, 3.x.x, 4.x.x, 5.x.x, 6.x.x, 7.x.x, 8.x.x | :warning: Retired                                                                                                                        |
| 9.x.x-beta, 10.x.x-beta                                     | :warning: Beta release (discontinued)                                                                                                    |
| 10.x.x                                                      | :heavy_check_mark: Stable ([migration guide](https://github.com/okta/okta-sdk-java/blob/master/MIGRATING.md#migrating-from-8xx-to-10xx)) |
| 11.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/blob/master/japicmp-11_0_0_vs_10_3_0.html))               |
| 12.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-12.0.0))                       |
| 13.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-13.0.0))                       |
| 14.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-14.0.0))                       |
| 15.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-15.0.0))                       |
| 16.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-16.0.0))                       |
| 17.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-17.0.0))                       |
| 18.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-18.0.0))                       |
| 19.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-19.0.0))                       |
| 20.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-20.0.0))                       |
| 21.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-21.0.0))                       |
| 22.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-22.0.0))                       |
| 23.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-23.0.0))                       |
| 24.x.x                                                      | :heavy_check_mark: Stable ([see changes](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-24.0.0))                       |
| 25.x.x                                                      | :heavy_check_mark: Stable ([see v25.0.0](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-25.0.0), [see v25.0.1](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-25.0.1), [migration guide](MIGRATING.md#migrating-from-24xx-to-2500)) |
| 26.x.x                                                      | :heavy_check_mark: Stable ([see v26.0.0](https://github.com/okta/okta-sdk-java/releases/tag/okta-sdk-root-26.0.0), [migration guide](MIGRATING.md#migrating-from-25xx-to-2600)) |

The latest release can always be found on the [releases page][github-releases].

## Migration Guide

If you're upgrading from a previous version, please review the migration guide:

| From Version | To Version | Migration Guide |
|--------------|------------|-----------------|
| 25.x | 26.x | [MIGRATING.md](MIGRATING.md#migrating-from-25xx-to-2600) |
| 24.x | 25.x | [MIGRATING.md](MIGRATING.md#migrating-from-24xx-to-2500) |
| 8.x | 10.x | [MIGRATING.md](MIGRATING.md#migrating-from-8xx-to-10xx) |

### Key Changes in v26.x

**v26.0.0 (Major Release)**
- **OpenAPI Spec Update**: Regenerated from spec 2026.44.0 (`management-minimal.yaml`); 726 operations, up from 699
- **New APIs**: Bot Protection, Custom Telephony Provider, Okta Managed User Accounts, Disaster Recovery, Interclient Trust Mappings, Identity Source groups, device OS accounts
- **Breaking Changes**: `PolicyApi.listPolicies` takes `PolicyType`; Email Server, Attack Protection and Agent Pools update-settings models reshaped; `ApplicationCrossAppAccessConnectionsApi` and `OktaPersonalSettingsApi` removed. See the [migration guide](MIGRATING.md#migrating-from-25xx-to-2600)
- **Unchanged**: `getUser`, `getDevice`, `listUserGroups`, `listDevices` keep their 25.x signatures, and all 25.x spec fixes are carried forward

For details, see the [changelog](CHANGELOG.md#release-v2600---openapi-spec-2026440).

### Key Changes in v25.x

**v25.0.1 (Breaking Change)**
- **Breaking Change**: `expirePasswordWithTempPassword` now returns `TempPassword` instead of `User` (#1622)

**v25.0.0 (Major Release)**
- **OpenAPI Spec Update**: Upgraded to v5.1.0 with 70+ new endpoints
- **Breaking Changes**: User object schema, Authenticator APIs, Factor APIs, Policy APIs
- **Custom Deserializers**: 9 new deserializers for proper polymorphic type handling
- **Enhanced Test Coverage**: 35 integration test suites
- **PagedIterable**: New thread-safe pagination (deprecates PaginationUtil)

For detailed information, see the [changelog](CHANGELOG.md#release-v2500---major-sdk-refactoring-and-enhanced-test-coverage).
 
## Need help?

If you run into problems using the SDK, you can:

* Ask questions on the [Okta Developer Forums][devforum]
* Post [issues][github-issues] here on GitHub (for code errors)

## Getting started

### Prerequisites

* Java 11 or later

To use this SDK, you will need to include the following dependencies:

For Apache Maven:

``` xml
<dependency>
    <groupId>com.okta.sdk</groupId>
    <artifactId>okta-sdk-api</artifactId>
    <version>${okta.sdk.version}</version>
</dependency>
<dependency>
    <groupId>com.okta.sdk</groupId>
    <artifactId>okta-sdk-impl</artifactId>
    <version>${okta.sdk.version}</version>
    <scope>runtime</scope>
</dependency>
```

For Gradle:

```groovy
compile "com.okta.sdk:okta-sdk-api:${okta.sdk.version}"
runtime "com.okta.sdk:okta-sdk-impl:${okta.sdk.version}"
```

where ${okta.sdk.version} is the latest published version in [Maven Central](https://search.maven.org/search?q=g:com.okta.sdk%20a:okta-sdk-api).

### SNAPSHOT Dependencies

Snapshots are deployed off of the 'master' branch to [OSSRH](https://oss.sonatype.org/) and can be consumed using the following repository configured for Apache Maven or Gradle:

```txt
https://oss.sonatype.org/content/repositories/snapshots/
```

You will also need:

* An Okta account, called an _organization_ (sign up for a free [developer organization](https://developer.okta.com/signup) if you need one)
* An [API token](https://developer.okta.com/docs/api/getting_started/getting_a_token)

Construct a client instance by passing it your Okta domain name and API token:

[//]: # (NOTE: code snippets in this README are updated automatically via a Maven plugin by running: mvn okta-code-snippet:snip)

[//]: # (method: createClient)
```java
ApiClient client = Clients.builder()
    .setOrgUrl("https://{yourOktaDomain}")  // e.g. https://dev-123456.okta.com
    .setClientCredentials(new TokenClientCredentials("{apiToken}"))
    .build();
```
[//]: # (end: createClient)

Hard-coding the Okta domain and API token works for quick tests, but for real projects you should use a more secure way of storing these values (such as environment variables). This library supports a few different configuration sources, covered in the [configuration reference](#configuration-reference) section.

## OAuth 2.0

Okta allows you to interact with Okta APIs using scoped OAuth 2.0 access tokens. Each access token enables the bearer to perform specific actions on specific Okta endpoints, with that ability controlled by which scopes the access token contains.

This SDK supports this feature only for service-to-service applications. Check out [our guides](https://developer.okta.com/docs/guides/implement-oauth-for-okta-serviceapp/overview/) to learn more about how to register a new service application using a private and public key pair.

Check out [our guide](https://developer.okta.com/docs/guides/implement-oauth-for-okta-serviceapp/main/#generate-the-jwk-using-the-admin-console) to learn how to generate a JWK and convert the same to PEM format which would be used as PrivateKey in `Client` creation.

When using this approach, you will not need an API Token because the SDK will request an access token for you. In order to use OAuth 2.0, construct a client instance by passing the following parameters:

[//]: # (method: createOAuth2Client)
```java
ApiClient client = Clients.builder()
    .setOrgUrl("https://{yourOktaDomain}")  // e.g. https://dev-123456.okta.com
    .setAuthorizationMode(AuthorizationMode.PRIVATE_KEY)
    .setClientId("{clientId}")
    .setKid("{kid}") // optional
    .setScopes(new HashSet<>(Arrays.asList("okta.users.manage", "okta.apps.manage", "okta.groups.manage")))
    .setPrivateKey("/path/to/yourPrivateKey.pem")
    // (or) .setPrivateKey("full PEM payload")
    // (or) .setPrivateKey(Paths.get("/path/to/yourPrivateKey.pem"))
    // (or) .setPrivateKey(inputStream)
    // (or) .setPrivateKey(privateKey)
    // (or) .setOAuth2AccessToken("access token string") // if set, private key (if supplied) will be ignored
    .build();
```
[//]: # (end: createOAuth2Client)

## Usage guide

These examples will help you understand how to use this library. You can also browse the full [API reference documentation][javadocs].

Once you initialize a `ApiClient` instance, you can pass this instance to the constructor of any API area clients (such as `UserApi`, `GroupApi`, `ApplicationApi` etc.).
You can start using these clients to call management APIs relevant to the chosen API area.

### Thread safety considerations

The SDK provides two approaches for fetching collections:

1. **`*Paged()` methods (Recommended)** - Thread-safe, lazy iteration with automatic pagination
2. **`list*()` methods** - Single-page fetch, suitable for simple use cases

The `*Paged()` methods (e.g., `listUsersPaged()`) return a `PagedIterable` that handles pagination automatically and is safe to use across multiple threads. Each iterator maintains its own state independently.

**Note:** The legacy `PaginationUtil.getAfter()` approach stores pagination metadata in thread-local state. When the SDK detects that multiple threads (more than 3) are accessing the same `ApiClient` instance, it emits a warning through the installed SLF4J logger. This warning is emitted once per `ApiClient` instance. We recommend migrating to the `*Paged()` methods for better thread safety.

### Non-Admin users

Non-admin users will require to be granted specific permissions to perform certain tasks and access resources.

Check out the following resources to learn more:
* [Custom admin roles](https://help.okta.com/en-us/content/topics/security/custom-admin-role/work-with-admin.htm)
* [Standard admin roles and permissions](https://help.okta.com/en-us/content/topics/security/administrators-admin-comparison.htm)

### Authenticate a User

This library should be used with the Okta management API. For authentication, we recommend using an OAuth 2.0 or OpenID Connect library such as [Spring Security OAuth](https://spring.io/projects/spring-security-oauth) or [Okta's Spring Boot integration](https://github.com/okta/okta-spring-boot). For [Okta Authentication API](https://developer.okta.com/docs/api/resources/authn) you can use [Authentication SDK](https://github.com/okta/okta-auth-java).

### Get a User

[//]: # (method: getUser)
```java
UserApi userApi = new UserApi(client);
userApi.getUser("userId", "application/json", "true");
```
[//]: # (end: getUser)

### List all Users

[//]: # (method: listAllUsers)
```java
UserApi userApi = new UserApi(client);
List<User> users = userApi.listUsers(null, null, null, null, null, null, null, null, null, null);

// stream
users.stream()
    .forEach(user -> {
      // do something
    });
```
[//]: # (end: listAllUsers)

For more examples of handling collections see the [pagination](#pagination) section below.

### Filter or search for Users

[//]: # (method: userSearch)
```java
UserApi userApi = new UserApi(client);

// search by email
List<User> users = userApi.listUsers(null, null, "profile.email eq \"jcoder@example.com\"", null, null, null, null, null, null, null);

// filter parameter
userApi.listUsers(null, null, null, null, "status eq \"ACTIVE\"", null, null, null, null, null);
```
[//]: # (end: userSearch)

### Create a User

[//]: # (method: createUser)
```java
UserApi userApi = new UserApi(client);
User user = UserBuilder.instance()
    .setEmail("joe.coder@example.com")
    .setFirstName("Joe")
    .setLastName("Code")
    .buildAndCreate(userApi);
```
[//]: # (end: createUser)

### Create a User with Group(s)

[//]: # (method: createUserWithGroups)
```java
UserApi userApi = new UserApi(client);
User user = UserBuilder.instance()
    .setEmail("joe.coder@example.com")
    .setFirstName("Joe")
    .setLastName("Code")
    .setGroups(Arrays.asList("groupId-1", "groupId-2"))
    .buildAndCreate(userApi);
```
[//]: # (end: createUserWithGroups)

### Update a User

[//]: # (method: updateUser)
```java
UserApi userApi = new UserApi(client);
UpdateUserRequest updateUserRequest = new UpdateUserRequest();
UserProfile userProfile = new UserProfile();
userProfile.setNickName("Batman");
updateUserRequest.setProfile(userProfile);
userApi.updateUser(user.getId(), updateUserRequest, true, null);
```
[//]: # (end: updateUser)

### Get and set custom attributes

Custom user profile attributes can be added with code like below, but
the respective property must first be associated to the User schema.
You can use the Profile Editor in your Org Administrator UI (Developer Console) or the Schemas API
to manage schema extensions.

Once you have created the custom attributes via UI, you can use the code below to get and set values:

[//]: # (method: updateUserWithCustomAttributes)
```java
UserApi userApi = new UserApi(client);
UpdateUserRequest updateUserRequest = new UpdateUserRequest();
UserProfile userProfile = new UserProfile();
userProfile.getAdditionalProperties().put("foo", "bar");
updateUserRequest.setProfile(userProfile);
userApi.updateUser(user.getId(), updateUserRequest, true, null);
```
[//]: # (end: updateUserWithCustomAttributes)

### Remove a User

[//]: # (method: deleteUser)
```java
UserApi userApi = new UserApi(client);

// deactivate first
userApi.deleteUser(user.getId(), false, null);

// see https://developer.okta.com/docs/api/openapi/okta-management/management/tag/User/#tag/User/operation/deleteUser
userApi.deleteUser(user.getId(), false, null);
```
[//]: # (end: deleteUser)

### List Groups

[//]: # (method: listGroups)
```java
GroupApi groupApi = new GroupApi(client);
List<Group> groups = groupApi.listGroups(null, null, null, null, null, null, null, null);
```
[//]: # (end: listGroups)

### Create a Group

[//]: # (method: createGroup)
```java
GroupApi groupApi = new GroupApi(client);
Group group = GroupBuilder.instance()
    .setName("a-group-name")
    .setDescription("Example Group")
    .buildAndCreate(groupApi);
```
[//]: # (end: createGroup)

### Add a User to a Group

[//]: # (method: assignUserToGroup)
```java
// create user
UserApi userApi = new UserApi(client);
User user = UserBuilder.instance()
    .setEmail("joe.coder@example.com")
    .setFirstName("Joe")
    .setLastName("Code")
    .buildAndCreate(userApi);

// create group
GroupApi groupApi = new GroupApi(client);
Group group = GroupBuilder.instance()
    .setName("a-group-name")
    .setDescription("Example Group")
    .buildAndCreate(groupApi);

// assign user to group
groupApi.assignUserToGroup(group.getId(), user.getId());
```
[//]: # (end: assignUserToGroup)

### List a User's enrolled Factors

[//]: # (method: listUserFactors)
```java
UserFactorApi userFactorApi = new UserFactorApi(client);
List<UserFactor> userFactors = userFactorApi.listFactors("userId");
```
[//]: # (end: listUserFactors)

### Get a User Factor

[//]: # (method: getUserFactor)
```java
UserFactorApi userFactorApi = new UserFactorApi(client);
UserFactor userFactor = userFactorApi.getFactor("userId", "factorId");
```
[//]: # (end: getUserFactor)

### Enroll a User in a new Factor

[//]: # (method: enrollUserInFactor)
```java
UserFactorApi userFactorApi = new UserFactorApi(client);
UserFactorSMSProfile UserFactorSMSProfile = new UserFactorSMSProfile();
UserFactorSMSProfile.setPhoneNumber("555 867 5309");
UserFactorSMS UserFactorSMS = new UserFactorSMS();
UserFactorSMS.setProvider(UserFactorProvider.OKTA.name());
UserFactorSMS.setFactorType(UserFactorType.SMS);
UserFactorSMS.setProfile(UserFactorSMSProfile);
userFactorApi.enrollFactor("userId", UserFactorSMS, true, "templateId", 30, true, null);
```
[//]: # (end: enrollUserInFactor)

### Activate a Factor

[//]: # (method: activateFactor)
```java
UserFactorApi userFactorApi = new UserFactorApi(client);
UserFactorCall userFactor = (UserFactorCall) userFactorApi.getFactor("userId", "factorId");
UserFactorActivateRequest userFactorActivateRequest = new UserFactorActivateRequest();
userFactorActivateRequest.setPassCode("123456");
userFactorApi.activateFactor("userId", "factorId", userFactorActivateRequest);
```
[//]: # (end: activateFactor)

### Verify a Factor

[//]: # (method: verifyFactor)
```java
UserFactorApi userFactorApi = new UserFactorApi(client);
UserFactor userFactor = userFactorApi.getFactor( "userId", "factorId");
UserFactorVerifyRequest userFactorVerifyRequest = new UserFactorVerifyRequest();
userFactorVerifyRequest.setPassCode("123456");
UserFactorVerifyResponse verifyUserFactorResponse =
    userFactorApi.verifyFactor("userId", "factorId", "templateId", 10, "xForwardedFor", "userAgent", "acceptLanguage", userFactorVerifyRequest);
```
[//]: # (end: verifyFactor)

### Create a SWA Application

[//]: # (method: createSwaApplication)
```java
ApplicationApi applicationApi = new ApplicationApi(client);
SwaApplicationSettingsApplication swaApplicationSettingsApplication = new SwaApplicationSettingsApplication();
swaApplicationSettingsApplication.buttonField("btn-login")
    .passwordField("txtbox-password")
    .usernameField("txtbox-username")
    .url("https://example.com/login.html");
SwaApplicationSettings swaApplicationSettings = new SwaApplicationSettings();
swaApplicationSettings.app(swaApplicationSettingsApplication);
BrowserPluginApplication browserPluginApplication = new BrowserPluginApplication();
browserPluginApplication.name(BrowserPluginApplication.NameEnum.TEMPLATE_SWA);
browserPluginApplication.label("Sample Plugin App");
browserPluginApplication.settings(swaApplicationSettings);

// create BrowserPluginApplication app type
BrowserPluginApplication createdApp =
        (BrowserPluginApplication) applicationApi.createApplication(browserPluginApplication, true, null);
```
[//]: # (end: createSwaApplication)

### Get an Application

[//]: # (method: getApplication)
```java
ApplicationApi applicationApi = new ApplicationApi(client);
BookmarkApplication bookmarkApp = (BookmarkApplication) applicationApi.getApplication("bookmark-app-id", null);
```
[//]: # (end: getApplication)

### List all Applications

[//]: # (method: listApplications)
```java
ApplicationApi applicationApi = new ApplicationApi(client);
List<Application> applications = applicationApi.listApplications(null, null, true, null, null, null, null, true);
```
[//]: # (end: listApplications)

### Get a Policy

[//]: # (method: getPolicy)
```java
PolicyApi policyApi = new PolicyApi(client);
Policy policy =
    policyApi.getPolicy("policy-id", null);
```
[//]: # (end: getPolicy)

### List Policies

[//]: # (method: listPolicies)
```java
PolicyApi policyApi = new PolicyApi(client);
List<Policy> policies = policyApi.listPolicies(PolicyType.PASSWORD, LifecycleStatus.ACTIVE.name(), null, null, null, null, null, null);
```
[//]: # (end: listPolicies)

### Get Bot Protection Configuration

[//]: # (method: getBotProtection)
```java
BotProtectionApi botProtectionApi = new BotProtectionApi(client);
BotProtectionConfiguration config = botProtectionApi.getBotProtectionConfiguration();

// DISABLED, LOG_ONLY or ENFORCED
BotProtectionMode mode = config.getMode();
```
[//]: # (end: getBotProtection)

### List Okta-Managed User Accounts

[//]: # (method: listOktaManagedUserAccounts)
```java
OktaManagedUserAccountApi accountApi = new OktaManagedUserAccountApi(client);

// limit, after (cursor), match (optional filter)
List<OktaManagedUserAccountResponse> accounts =
    accountApi.listOktaManagedUserAccounts(20, null, null);
```
[//]: # (end: listOktaManagedUserAccounts)

### List System Logs
[//]: # (method: listSysLogs)
```java
SystemLogApi systemLogApi = new SystemLogApi(client);

// use a filter (start date, end date, filter, or query, sort order) all options are nullable
List<LogEvent> logEvents =
    systemLogApi.listLogEvents(null, null, null, "interestingURI.com", null, 100, "ASCENDING");
```
[//]: # (end: listSysLogs)

### Call other API endpoints

Not every API endpoint is represented by a method in this library. You can call any Okta management API endpoint using this generic syntax:

[//]: # (method: callAnotherEndpoint)
```java
ApiClient apiClient = buildApiClient("orgBaseUrl", "apiKey");

// Create a User
String email = "joe.coder+" + UUID.randomUUID() + "@example.com";
UserProfile userProfile = new UserProfile()
    .firstName("Joe")
    .lastName("Coder")
    .email(email)
    .mobilePhone("1234567890")
    .login(email);
CreateUserRequest createUserRequest = new CreateUserRequest();
createUserRequest.setProfile(userProfile);
List<com.okta.sdk.resource.client.Pair> queryParams = new ArrayList<com.okta.sdk.resource.client.Pair>();
queryParams.addAll(client.parameterToPair("activate", "true"));
queryParams.addAll(client.parameterToPair("provider", null));
queryParams.addAll(client.parameterToPair("nextLogin", null));
List<com.okta.sdk.resource.client.Pair> collectionQueryParams = new ArrayList<com.okta.sdk.resource.client.Pair>();
Map<String, String> headerParams = new HashMap<String, String>();
Map<String, String> cookieParams = new HashMap<String, String>();
Map<String, Object> formParams = new HashMap<String, Object>();
TypeReference<com.okta.sdk.resource.model.User> returnType = new TypeReference<com.okta.sdk.resource.model.User>() {
};
com.okta.sdk.resource.model.User user = client.invokeAPI(
    "/api/v1/users",
    "POST",
    queryParams,
    collectionQueryParams,
    new StringJoiner("&").toString(),
    createUserRequest,
    headerParams,
    cookieParams,
    formParams,
    "application/json",
    "application/json",
    new String[] { "apiToken", "oauth2" },
    returnType);
```
[//]: # (end: callAnotherEndpoint)

### Pagination

#### Recommended Approach (v25.0.0+)

Collections can be fetched with the new `PagedIterable` for automatic, thread-safe pagination:

[//]: # (method: paginateNew)
```java
UserApi userApi = new UserApi(client);

// listUsersPaged(contentType, search, filter, q, after, limit, sortBy, sortOrder, fields, expand)
Iterable<User> users = userApi.listUsersPaged(null, null, null, null, null, 200, null, null, null, null);
for (User user : users) {
    System.out.println("User: " + user.getProfile().getLogin());
}

// Or collect all users
List<User> allUsers = new ArrayList<>();
for (User user : userApi.listUsersPaged(null, null, null, null, null, 200, null, null, null, null)) {
    allUsers.add(user);
}
```
[//]: # (end: paginateNew)

**With filters and search:**

[//]: # (method: paginateFiltered)
```java
UserApi userApi = new UserApi(client);

// Filter by status
for (User user : userApi.listUsersPaged(null, null, "status eq \"ACTIVE\"", null, null, 200, null, null, null, null)) {
    System.out.println(user.getProfile().getEmail());
}

// Search by email prefix
for (User user : userApi.listUsersPaged(null, "profile.email sw \"admin\"", null, null, null, 200, null, null, null, null)) {
    System.out.println(user.getProfile().getEmail());
}
```
[//]: # (end: paginateFiltered)

| Parameter | Purpose | Example |
|-----------|---------|---------|
| `filter` | SCIM filter expression | `status eq "ACTIVE"` |
| `search` | Search expression | `profile.email sw "admin"` |
| `q` | Simple search across firstName, lastName, email | `John` |

#### Legacy Approach (Deprecated)

> ⚠️ **Deprecated:** The `PaginationUtil.getAfter()` method is deprecated and will be **removed in a future major release**. Please migrate to the `PagedIterable` approach above.

[//]: # (method: paginate)
```java
UserApi userApi = new UserApi(client);
List<User> users = new ArrayList<>();
String after = null;

// DEPRECATED - Use PagedIterable instead (will be removed in a future major release)
do {
    users.addAll(userApi.listUsers(null, null, null, null, null, null, null, after, null, null));
    after = PaginationUtil.getAfter(userApi.getApiClient()); // Deprecated!
} while (StringUtils.isNotBlank(after));
```
[//]: # (end: paginate)

### Thread Safety

Each instance of the SDK `Client` owns its own HTTP connection pool and cache. The `*Paged()` methods (e.g., `listUsersPaged()`) are thread-safe - each iterator maintains independent state and can be used concurrently.

For legacy pagination using `PaginationUtil.getAfter()`, sharing an `ApiClient` across multiple threads may cause state leakage between requests handled by the same thread (especially in thread pool environments). The SDK will emit a warning when it detects multi-threaded access patterns. See the [Pagination Changes](MIGRATING.md#pagination-changes) section in the migration guide for details on migrating to the thread-safe `PagedIterable` approach.

The underlying resources are released when the instance becomes eligible for garbage collection.

<a name="spring-support"></a>
## Inject the Okta Java SDK in Spring

To integrate the Okta Java SDK into your Spring Boot application you just need to add a dependency:

```xml
<dependency>
    <groupId>com.okta.spring</groupId>
    <artifactId>okta-spring-sdk</artifactId>
    <version>${okta.spring.version}</version>
</dependency>
```

Then define the following properties:

| Key | Description |
------|--------------
| `okta.client.orgUrl` | Your Okta Url: `https://{yourOktaDomain}`, i.e. `https://dev-123456.okta.com` |
| `okta.client.token` | An Okta API token, see [creating an API token](https://developer.okta.com/docs/api/getting_started/getting_a_token) for more info. |

**NOTE:** The configuration techniques described in the [configuration reference](#configuration-reference) section will work as well.

All that is left is to inject the client (`com.okta.sdk.client.Client`)! Take a look at [this post](https://spring.io/blog/2007/07/11/setter-injection-versus-constructor-injection-and-the-use-of-required/) for more info on the best way to inject your beans.

For more information check out the [Okta Spring Boot Starter](https://github.com/okta/okta-spring-boot/) project!

## Configuration reference
  
This library looks for configuration in the following sources:

0. An `okta.yaml` at the root of the applications classpath
0. An `okta.yaml` file in a `.okta` folder in the current user's home directory (`~/.okta/okta.yaml` or `%userprofile%\.okta\okta.yaml`)
0. Environment variables
0. Java System Properties
0. Configuration explicitly set programmatically (see the example in [Getting started](#getting-started))
 
Higher numbers win. In other words, configuration passed via the constructor will override configuration found in environment variables, which will override configuration in `okta.yaml` (if any), and so on.
 
### YAML configuration
 
The full YAML configuration looks like:
 
```yaml
okta:
  client:
    connectionTimeout: 30 # seconds
    orgUrl: "https://{yourOktaDomain}" # i.e. https://dev-123456.okta.com
    proxy:
      port: null
      host: null
      username: null
      password: null
    token: yourApiToken
    requestTimeout: 0 # seconds
    rateLimit:
      maxRetries: 4
```
 
### Environment variables
 
Each one of the configuration values above can be turned into an environment variable name with the `_` (underscore) character:
 
* `OKTA_CLIENT_CONNECTIONTIMEOUT`
* `OKTA_CLIENT_TOKEN`
* and so on

### System properties

Each one of the configuration values written in 'dot' notation to be used as a Java system property:
* `okta.client.connectionTimeout`
* `okta.client.token`
* and so on

## Connection Retry

By default, this SDK will **retry** requests that return with response code `503`, `504`, `429`(caused by rate limiting), or socket/connection exceptions.

Default configuration tells SDK to retry requests up to 4 times without time limitation:
```properties
okta.client.requestTimeout = 0 //Sets the maximum number of seconds to wait when retrying before giving up.
okta.client.rateLimit.maxRetries = 4 //Sets the maximum number of attempts to retrying before giving up.
```

Note: a `429` response includes a server-supplied `x-rate-limit-reset` header telling the SDK how long to wait before retrying. That value is untrusted input, so the SDK always caps how long it will actually sleep for a single `429` retry: to `requestTimeout` if you've set it explicitly, or to a 20 second default ceiling otherwise (the same ceiling already applied to `503`/`504` retries). Set `requestTimeout` explicitly if your use case legitimately needs a longer per-retry wait than 20 seconds.

For interactive clients (i.e. web pages) it is optimal to set `requestTimeout` to be 10 sec (or less, based on your needs), and the `maxRetries` attempts to be 0.
This means the requests will retry as many times as possible within 10 seconds:

```properties
okta.client.requestTimeout = 10
okta.client.rateLimit.maxRetries = 0
```

(or)
 
```java
import com.okta.sdk.client.Client;
import com.okta.sdk.client.Clients;

Client client = Clients.builder()
                .setRetryMaxElapsed(10)
                .setRetryMaxAttempts(0)
                .build();
```

For batch/non-interactive processes optimal values are opposite. It is optimal to set `requestTimeout` to be 0, and the `maxRetries` attempts to be 5.
The SDK will retry requests up to 5 times before failing:
```properties
okta.client.requestTimeout = 0
okta.client.rateLimit.maxRetries = 5
```

If you need to limit execution time and retry attempts, you can set both `requestTimeout` and the `maxRetries`.
For example, the following example would retry up to 15 times within 30 seconds:
```properties
okta.client.requestTimeout = 30
okta.client.rateLimit.maxRetries = 15
```

To disable the retry functionality you need to set `maxRetries` to zero:
```properties
okta.client.rateLimit.maxRetries = 0
```

## Caching

By default, a simple production-grade in-memory CacheManager will be enabled when the Client instance is created. This CacheManager implementation has the following characteristics:

- It assumes a default time-to-live and time-to-idle of 1 hour for all cache entries.
- It auto-sizes itself based on your application's memory usage. It will not cause OutOfMemoryExceptions.

**The default cache manager is not suitable for an application deployed across multiple JVMs.**

This is because the default implementation is 100% in-memory (in-process) in the current JVM. If more than one JVM is deployed with the same application codebase - for example, a web application deployed on multiple identical hosts for scaling or high availability - each JVM would have it's own in-memory cache.

As a result, if your application that uses an Okta Client instance is deployed across multiple JVMs, you SHOULD ensure that the Client is configured with a CacheManager implementation that uses coherent and clustered/distributed memory.

See the [`ClientBuilder` Javadoc](https://developer.okta.com/okta-sdk-java/apidocs/com/okta/sdk/client/ClientBuilder) for more details on caching.

### Caching for applications deployed on a single JVM

If your application is deployed on a single JVM and you still want to use the default CacheManager implementation, but the default cache configuration does not meet your needs, you can specify a different configuration. For example:

[//]: # (method: complexCaching)
```java
Caches.newCacheManager()
    .withDefaultTimeToLive(300, TimeUnit.SECONDS) // default
    .withDefaultTimeToIdle(300, TimeUnit.SECONDS) //general default
    .withCache(forResource(User.class) //User-specific cache settings
        .withTimeToLive(1, TimeUnit.HOURS)
        .withTimeToIdle(30, TimeUnit.MINUTES))
    .withCache(forResource(Group.class) //Group-specific cache settings
        .withTimeToLive(1, TimeUnit.HOURS))
    //... etc ...
    .build();
```
[//]: # (end: complexCaching)

### Disable Caching

While production applications will usually enable a working CacheManager as described above, you might wish to disable caching entirely. You can do this by configuring a disabled CacheManager instance. For example:

[//]: # (method: disableCaching)
```java
ApiClient client = Clients.builder()
    .setCacheManager(Caches.newDisabledCacheManager())
    .build();
```
[//]: # (end: disableCaching)

## WireMock Integration Testing

WireMock can be configured to serve HTTPS with a self-signed certificate and custom KeyStore. The SDK's HTTP client can be configured with a custom SSLContext and TrustManager to accept the certificate. This implementation demonstrates both: automatic self-signed certificate generation, WireMock HTTPS configuration, and SDK HTTP client setup with a custom TrustManager. It also uses dynamic port allocation for thread-safe parallel test execution.

### Running the Tests

```bash
mvn test -Dtest=WireMockOktaClientTest -pl integration-tests
```

See the complete implementation in `integration-tests/src/test/java/com/okta/sdk/tests/WireMockOktaClientTest.java`.

## Building the SDK


In most cases, you won't need to build the SDK from source. If you want to build it yourself, take a look at the [build instructions wiki](https://github.com/okta/okta-sdk-java/wiki/Build-It) (though just cloning the repo and running `mvn install` should get you going).

> **Note**: The SDK uses a large OpenAPI specification file (~89,000 lines). If you encounter memory issues during build:
> 
> 1. Ensure `.mvn/jvm.config` is present with appropriate settings:
>    ```
>    -Xmx2g
>    -DmaxYamlCodePoints=5000000
>    ```
> 
> 2. Ensure `.mvn/maven.config` has SnakeYAML limits:
>    ```
>    -Dsnakeyaml.codepoint.limit=5000000
>    ```
 
## Contributing
 
We are happy to accept contributions and PRs! Please see the [contribution guide](CONTRIBUTING.md) to understand how to structure a contribution.

[devforum]: https://devforum.okta.com/
[javadocs]: https://developer.okta.com/okta-sdk-java/
[lang-landing]: https://developer.okta.com/code/java/
[github-issues]: https://github.com/okta/okta-sdk-java/issues
[github-releases]: https://github.com/okta/okta-sdk-java/releases

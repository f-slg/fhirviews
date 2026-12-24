# SMART on FHIR authentication (OAuth2)

Create the authentication settings passed to
[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md)
in the `auth` argument, for servers protected with [SMART on
FHIR](https://hl7.org/fhir/smart-app-launch/):

## Usage

``` r
fhir_auth_client(
  id,
  secret,
  scopes = "system/*.read",
  token_url = NULL,
  secret_in = NULL
)

fhir_auth_backend_service(
  id,
  private_key,
  scopes = "system/*.read",
  kid = NULL,
  password = NULL,
  token_url = NULL
)

fhir_auth_interactive(
  id,
  scopes = c("openid", "fhirUser", "launch/patient", "patient/*.read"),
  secret = NULL,
  authorize_url = NULL,
  token_url = NULL,
  redirect_uri = "http://localhost:1410/",
  cache_disk = FALSE
)
```

## Arguments

- id:

  Client identifier (`client_id`) registered with the authorization
  server.

- secret:

  Client secret (`client_secret`). To keep it out of your code, store it
  in an environment variable and use, for example,
  `Sys.getenv("FHIR_SECRET")`. It is optional in
  `fhir_auth_interactive()` (only for confidential clients).

- scopes:

  Vector of SMART scopes, for example
  `c("system/Patient.read", "system/Observation.read")` or, in SMART v2,
  `"system/*.rs"`. The default uses the SMART v1 syntax (`.read`), which
  most v2 servers also accept; if the server only supports v2, write the
  scopes with `.rs`.

- token_url:

  URL of the token endpoint. If `NULL`, it is discovered.

- secret_in:

  How the secret is sent when requesting the token: `"header"` (HTTP
  Basic, `client_secret_basic`) or `"body"` (`client_secret_post`). If
  `NULL`, the header is used unless the server states that it only
  supports the body.

- private_key:

  RSA private key (at least 2048 bits, RS384 signature) or EC private
  key on the P-384 curve (ES384 signature): path to a PEM file, the PEM
  text or a `key` object of the 'openssl' package. The matching public
  key (its JWKS) must be registered with the server.

- kid:

  Key identifier (`kid`) written in the header of the JWT; SMART
  requires it so that the server can choose the public key.

- password:

  Password of the private key, if it is encrypted.

- authorize_url:

  URL of the authorization endpoint. If `NULL`, it is discovered.

- redirect_uri:

  Redirect URL registered for the client. With a local address
  (`http://localhost:port/`), R receives the response from the browser
  (requires the 'httpuv' package).

- cache_disk:

  If `TRUE`, stores the token on disk (encrypted by 'httr2') to avoid
  logging in again in every R session.

## Value

An object of class `fhir_auth` for the `auth` argument of
[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

## Details

- `fhir_auth_client()`: *client credentials* flow with a shared secret
  (symmetric confidential client).

- `fhir_auth_backend_service()`: [SMART Backend
  Services](https://hl7.org/fhir/smart-app-launch/backend-services.html),
  *client credentials* in which the client identifies itself with a JWT
  signed (RS384 or ES384) with its private key, without a shared secret.
  It is the usual flow between systems (exports, dashboards, ETL).

- `fhir_auth_interactive()`: *authorization code* flow with PKCE and
  *standalone* launch: opens the browser so that a person can log in and
  authorize the access. Only in interactive sessions.

If `token_url` (or `authorize_url`, in the interactive flow) is not
given,
[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md)
discovers it with
[`fhir_smart_configuration()`](https://f-slg.github.io/fhirviews/reference/fhir_smart_configuration.md).
The token is requested with the first request, kept in memory, renewed
when it expires (or with the *refresh token*, in the interactive flow)
and only sent to URLs of the FHIR server itself. Neither the token, the
secret nor the key are shown when the connection or this object is
printed.

## See also

[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md),
[`fhir_smart_configuration()`](https://f-slg.github.io/fhirviews/reference/fhir_smart_configuration.md).

## Examples

``` r
if (FALSE) { # interactive()
# Client with a secret (client credentials)
con <- fhir_connect(
  "https://fhir.example.org/r4",
  auth = fhir_auth_client("my-client", Sys.getenv("FHIR_SECRET"),
                          scopes = "system/*.read")
)

# SMART Backend Services with a private key
con <- fhir_connect(
  "https://fhir.example.org/r4",
  auth = fhir_auth_backend_service(
    "my-client", "~/.keys/fhir-private.pem",
    scopes = c("system/Patient.read", "system/Observation.read"),
    kid = "key-2026"
  )
)

# Log in with the browser (authorization code + PKCE)
con <- fhir_connect(
  "https://launch.smarthealthit.org/v/r4/fhir",
  auth = fhir_auth_interactive("my-app")
)
}
```

# LDAP CA certificates

Place your LDAP/Active Directory root CA here for TLS verification:

- `ldap-ca.pem` — PEM format (recommended)
- `ldap-ca.cer` — DER format (optional)

Then deploy with:

```bash
STACK_FILE=examples/docker-stack.ldap.yml make deploy
```

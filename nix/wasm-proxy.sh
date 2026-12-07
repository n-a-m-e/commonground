# The Nixpkgs Gradle hook configures the JVM's proxy/trust store.
# Kotlin/Wasm launches Node/Yarn as a separate process. Explicitly use the
# same temporary recording/replay CA and proxy; never disable TLS checks.
if [ -n "${MITM_CACHE_CA:-}" ]; then
    test -r "$MITM_CACHE_CA"
    export NODE_EXTRA_CA_CERTS="$MITM_CACHE_CA"
    export npm_config_cafile="$MITM_CACHE_CA"
    export npm_config_strict_ssl=true
    proxy="http://$MITM_CACHE_HOST:$MITM_CACHE_PORT"
    export http_proxy="$proxy" https_proxy="$proxy"
    export HTTP_PROXY="$proxy" HTTPS_PROXY="$proxy"
    export npm_config_proxy="$proxy" npm_config_https_proxy="$proxy"
    echo "Kotlin/Wasm: configured Node/Yarn to use the Nix dependency proxy with TLS validation"
fi

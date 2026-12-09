// Minimal browser asset rules following Trixnity v5.10.1's webpack-olm.js.
// https://github.com/connect2x-de/trixnity/blob/v5.10.1/webpack.config.d/webpack-olm.js
config.resolve = config.resolve || {};
config.resolve.fallback = { ...config.resolve.fallback, crypto: false, fs: false, path: false };
config.module = config.module || {};
config.module.rules = [...(config.module.rules || []), { test: /\.wasm$/, type: "asset/resource" }];

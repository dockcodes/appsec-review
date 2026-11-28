const { defineConfig } = require('@vue/cli-service');

module.exports = defineConfig({
  productionSourceMap: true,
  runtimeCompiler: true,
  css: { sourceMap: false },
  devServer: {
    port: 8080,
    allowedHosts: 'all',
  },
  chainWebpack: (config) => {
    config.plugin('define').tap((args) => {
      Object.assign(args[0], {
        __VUE_PROD_DEVTOOLS__: 'true',
        __VUE_PROD_HYDRATION_MISMATCH_DETAILS__: 'false',
      });
      return args;
    });
  },
});

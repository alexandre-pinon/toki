export default ({ config }) => {
  const profile = process.env.APP_PROFILE || "prod";

  return {
    ...config,
    name: profile === "prod" ? "Toki" : profile === "preview" ? "Toki (Preview)" : "Toki (Dev)",
    slug: "toki",
    version: "1.1.0",
    orientation: "portrait",
    icon: "./assets/images/toki_logo.png",
    scheme: "toki",
    userInterfaceStyle: "automatic",
    newArchEnabled: true,

    // used by eas updates
    updates: {
      url: "https://u.expo.dev/0405d06b-39b8-4e1b-9ecf-8d18b75fd7ef",
    },
    runtimeVersion: {
      policy: "appVersion",
    },

    ios: {
      supportsTablet: true,
      usesAppleSignIn: true,
      config: {
        usesNonExemptEncryption: false,
      },
      bundleIdentifier: profile === "prod" ? "com.alexandrepinon.toki" : `com.alexandrepinon.toki.${profile}`,
    },

    android: {
      adaptiveIcon: {
        foregroundImage: "./assets/images/adaptive-icon.png",
        backgroundColor: "#ffffff",
      },
      edgeToEdgeEnabled: true,
      package: profile === "prod" ? "com.alexandrepinon.toki" : `com.alexandrepinon.toki.${profile}`,
      permissions: ["android.permission.RECORD_AUDIO"],
    },

    web: {
      bundler: "metro",
      output: "static",
      favicon: "./assets/images/favicon.png",
    },

    plugins: [
      "expo-router",
      "expo-web-browser",
      "expo-apple-authentication",
      [
        "expo-splash-screen",
        {
          image: "./assets/images/toki_splash_screen.png",
          imageWidth: 172,
          resizeMode: "cover",
          backgroundColor: "#ffffff",
        },
      ],
      [
        "@react-native-google-signin/google-signin",
        {
          iosUrlScheme: "com.googleusercontent.apps.876817290985-28t9ssm2jeap87i6cirdjg22u9fnaur9",
        },
      ],
      [
        "expo-image-picker",
        {
          photosPermission: "The app accesses your photos to let you choose images for your recipes.",
        },
      ],
      "expo-font",
    ],

    experiments: {
      typedRoutes: true,
    },

    extra: {
      router: {},
      eas: {
        projectId: "0405d06b-39b8-4e1b-9ecf-8d18b75fd7ef",
      },
      profile,
      appStoreUrl: "https://apps.apple.com/fr/app/toki",
    },
  };
};

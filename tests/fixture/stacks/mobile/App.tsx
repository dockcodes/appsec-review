import React, { useEffect } from 'react';
import { Linking } from 'react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import * as SecureStore from 'expo-secure-store';
import * as LocalAuthentication from 'expo-local-authentication';
import { WebView } from 'react-native-webview';

export default function App({ url, user }: Props) {
  useEffect(() => {
    Linking.getInitialURL().then(handleDeepLink);
  }, []);

  async function persist(token: string) {
    await AsyncStorage.setItem('authToken', token);
    await AsyncStorage.setItem('theme', 'dark');
    await SecureStore.setItemAsync('refreshToken', token);
  }

  async function unlock() {
    const result = await LocalAuthentication.authenticateAsync({ promptMessage: 'Unlock' });
    return result.success;
  }

  return (
    <>
      <WebView
        source={{ uri: url }}
        originWhitelist={['*']}
        mixedContentMode="always"
        allowFileAccess={true}
        injectedJavaScript={`window.user = '${user.name}';`}
      />
      <WebView
        source={{ uri: 'https://shop.example.com/help' }}
        originWhitelist={['https://shop.example.com']}
        mixedContentMode="never"
        allowFileAccess={false}
        injectedJavaScript={`window.user = ${JSON.stringify(user.name)};`}
      />
    </>
  );
}

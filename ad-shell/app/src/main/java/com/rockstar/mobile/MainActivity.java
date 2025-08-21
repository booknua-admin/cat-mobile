package com.rockstar.mobile;

import androidx.appcompat.app.AppCompatActivity;

import android.Manifest;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

public class MainActivity extends AppCompatActivity {

    private static final String TAG = "MainActivity";

    private WebView webView;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        webView = findViewById(R.id.webView);

        // 基础设置
        WebSettings webSettings = webView.getSettings();
        webSettings.setJavaScriptEnabled(true);
        webSettings.setDomStorageEnabled(true); // 关键：启用 DOM Storage
        webSettings.setDatabaseEnabled(true);
        webSettings.setCacheMode(WebSettings.LOAD_DEFAULT);

        // 允许混合内容（如果网页包含 HTTP 资源）
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            webSettings.setMixedContentMode(WebSettings.MIXED_CONTENT_ALWAYS_ALLOW);
        }

        // 设置自定义 WebViewClient 以处理错误
        webView.setWebViewClient(new WebViewClient() {
            @Override
            public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
                Log.e(TAG, "加载错误: " + error.getDescription());
            }

            @Override
            public void onPageFinished(WebView view, String url) {
                // 页面加载完成后注入修复代码
                injectErrorHandlingJS();
            }
        });

        // 启用调试（可选）
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
            WebView.setWebContentsDebuggingEnabled(true);
        }

        webView.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                String url = request.getUrl().toString();
                Log.i(TAG, "URL Loading:" + url);
                // 检查是否是 WhatsApp 链接
                if (url.startsWith("https://wa.me/") || url.startsWith("whatsapp://")) {
                    try {
                        // 尝试用 Intent 跳转
                        Intent intent = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
                        startActivity(intent);
                        return true; // 表示已处理此链接
                    } catch (Exception e) {
                        // 如果 WhatsApp 未安装，提示用户
                        Toast.makeText(MainActivity.this, "请先安装 WhatsApp", Toast.LENGTH_SHORT).show();
                    }
                    return true;
                }

                // 其他链接继续在 WebView 中加载
                view.loadUrl(url);
                return true;
            }
        });


        // 设置 WebViewClient 以便在应用内打开链接，而不是在外部浏览器中
//        webView.setWebViewClient(new WebViewClient());

        // 加载指定的 URL
        String url = "https://cj-dev.rockstar-automations.com/cj-1.5/nonetelco/index.html";
        webView.loadUrl(url);
    }

    // 注入 JavaScript 错误处理
    private void injectErrorHandlingJS() {
        webView.evaluateJavascript(
                "(function() {" +
                        "   window.onerror = function(message, source, lineno, colno, error) {" +
                        "       console.log('JS Error: ' + message);" +
                        "       return true;" + // 阻止错误继续传播
                        "   };" +
                        "})();",
                null
        );
    }

    @Override
    public void onBackPressed() {
        if (webView.canGoBack()) {
            webView.goBack();
        } else {
            super.onBackPressed();
        }
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
    }
}
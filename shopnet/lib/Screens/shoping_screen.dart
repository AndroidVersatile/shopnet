import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class ShopingScreen extends StatefulWidget {
  final String username;
  final String password;
  final InAppWebViewController? preloadedController;
  const ShopingScreen(
      {super.key,
      this.preloadedController,
      required this.username,
      required this.password});

  @override
  State<ShopingScreen> createState() => _ShopingScreenState();
}

class _ShopingScreenState extends State<ShopingScreen> {
  InAppWebViewController? webViewController;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    // Initialize the webViewController if it's not preloaded
    webViewController = widget.preloadedController;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: WillPopScope(
        onWillPop: _onWillPop,
        child: Scaffold(
          body: Column(
            children: [
              if (isLoading) const LinearProgressIndicator(),
              Expanded(
                child: Stack(
                  children: [
                    InAppWebView(
                      initialUrlRequest: URLRequest(
                        url: WebUri(
                            'http://shopnetportal.versatileitsolution.com/app-index.php?username=${widget.username}&password=${widget.password}&device=m'),
                      ),
                      onWebViewCreated: (InAppWebViewController controller) {
                        webViewController = controller;
                        webviewJavaScriptHandlers(controller, context);
                      },
                      onLoadStart: (controller, url) {
                        setState(() {
                          isLoading = true;
                        });
                      },
                      onLoadStop: (controller, url) {
                        setState(() {
                          isLoading = false;
                        });
                        print('WebView URL Exact: $url'); // P rint the exact URL
                        print('Username: ${widget.username}'); // Print username
                        print('Password: ${widget.password}'); // Print password
                      },
                      onDownloadStartRequest: (controller, url) async {
                        await controller.evaluateJavascript(
                          source: blobToBinaryJsCode.replaceAll(
                            "blobUrlPlaceholder",
                            url.url.toString(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _onWillPop() async {
    if (await webViewController?.canGoBack() ?? false) {
      webViewController?.goBack();
      return false;
    } else {
      return true;
    }
  }

  final String blobToBinaryJsCode = r"""
    var xhr = new XMLHttpRequest();
    var blobUrl = "blobUrlPlaceholder";
    xhr.open('GET', blobUrl, true);
    xhr.responseType = 'blob';
    xhr.onload = function(e) {
        if (this.status == 200) {
            var blob = this.response;
            var reader = new FileReader();
            reader.readAsArrayBuffer(blob);
            reader.onloadend = function() {
                var binary = '';
                var bytes = new Uint8Array(reader.result);
                var len = bytes.byteLength;
                for (var i = 0; i < len; i++) {
                    binary += String.fromCharCode(bytes[i]);
                }
                var base64data = btoa(binary);
                window.flutter_inappwebview.callHandler('blobToBinaryHandler', base64data, 'application/vnd.ms-excel');
            };
        }
    };
    xhr.send();
    """;

  void webviewJavaScriptHandlers(
      InAppWebViewController controller, BuildContext context) {
    const String webViewHandlerName = 'blobToBinaryHandler';

    controller.addJavaScriptHandler(
      handlerName: webViewHandlerName,
      callback: (data) async {
        if (data.isNotEmpty) {
          final String byteString = data[0];
          final String receivedMimeType = data[1];
          final String yourExtension =
              _mapMimeTypeToYourExtension(receivedMimeType);

          if (byteString.isNotEmpty && yourExtension.isNotEmpty) {
            await _createFileFromBytes(byteString,
                'downloaded_file_${DateTime.now().microsecondsSinceEpoch}.$yourExtension');
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Invalid binary data or MIME type.')));
          }
        }
      },
    );
  }

  String _mapMimeTypeToYourExtension(String mimeType) {
    if (mimeType == 'application/vnd.ms-excel' ||
        mimeType == 'application/x-excel' ||
        mimeType == 'application/x-msexcel') {
      return 'xls';
    }
    if (mimeType == 'application/pdf') return 'pdf';
    if (mimeType == 'image/jpeg') return 'jpg';
    if (mimeType == 'text/plain') return 'txt';
    return 'xls';
  }

  Future<void> _createFileFromBytes(String byteString, String fileName) async {
    try {
      // Request necessary permissions
      await _requestPermissions();

      // Define the directory for saving the file
      Directory? directory = await getExternalStorageDirectory();
      if (directory == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not get directory path')),
        );
        return;
      }

      // Append the current timestamp to the file name
      String timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      String filePath = '${directory.path}/$timestamp-$fileName';

      print('Saving file to: $filePath');

      // Decode the base64 string into bytes
      List<int> bytes = base64Decode(byteString);

      // Save the file
      File savedFile = File(filePath);
      await savedFile.writeAsBytes(bytes);

      // Notify the user and attempt to open the file
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File saved to: $filePath')),
      );

      OpenResult result = await OpenFile.open(filePath);
      if (result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open file')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving file: $e')),
      );
    }
  }

  Future<void> _requestPermissions() async {
    if (await Permission.storage.isGranted ||
        await Permission.manageExternalStorage.isGranted) {
      return;
    } else {
      if (await Permission.storage.request().isGranted ||
          await Permission.manageExternalStorage.request().isGranted) {
        return;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permission denied')),
        );
      }
    }
  }
}

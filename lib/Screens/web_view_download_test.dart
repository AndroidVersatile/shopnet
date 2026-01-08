import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'login_screen.dart';

class WebviewDownloadTest extends StatefulWidget {
  final InAppWebViewController? preloadedController;

  const WebviewDownloadTest({Key? key, this.preloadedController, required String firstName, required String idno})
      : super(key: key);

  @override
  State<WebviewDownloadTest> createState() => _WebviewDownloadTestState();
}

class _WebviewDownloadTestState extends State<WebviewDownloadTest> {
  InAppWebViewController? webViewController;
  bool isLoading = true;
  String initialUrl = '';
  String username = '';
  String password = '';
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    webViewController = widget.preloadedController;
    _loadSavedCredentials();
  }
  Future<void> _loadSavedCredentials() async {
    final savedUsername = await _secureStorage.read(key: 'username');
    final savedPassword = await _secureStorage.read(key: 'password');

    if (savedUsername != null && savedPassword != null) {
      setState(() {
        username = savedUsername;
        password = savedPassword;
      });
      _fetchDashboardLink();
    }
  }

  Future<void> _fetchDashboardLink() async {
    if (username.isEmpty || password.isEmpty) {
      return;
    }

    final String apiUrl =
        'http://shopnet.versatileitsolution.com/ecommapi/api/home/getMemberDashboardLink?Username=$username&Password=$password&Device=M';

    try {
      final response = await http.get(Uri.parse(apiUrl));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        if (data['Success'] == true) {
          String dashboardUrl = data['data'];
          dashboardUrl = dashboardUrl.replaceAll('"', '');
          setState(() {
            initialUrl = dashboardUrl;
          });
          print('Updated initialUrl: $initialUrl');
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to load the dashboard link')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error fetching dashboard link')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:AppBar(
        backgroundColor: Color(0xFF1A3C64),
     flexibleSpace: Padding(
          padding: const EdgeInsets.only(left:15,top: 20),
          child: Align(
            alignment:Alignment.centerLeft,
            child: Container(
              width: 110,
              child: Image.asset(
                'assets/logo.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),

        actions: [
          IconButton(onPressed:(){
         Navigator.pushReplacement(
          context,
        MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  },
           icon:Icon(Icons.logout,size:20,color: Colors.white,)
          )
        ],
      ),
     body: SafeArea(
        child: WillPopScope(
          onWillPop: _onWillPop,
          child: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      if (initialUrl.isNotEmpty)
                        InAppWebView(
                          initialUrlRequest: URLRequest(
                            url: WebUri(initialUrl),
                          ),
                          onWebViewCreated: (InAppWebViewController controller) {
                            webViewController ??= controller;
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

                            print('WebView initialUrl: $initialUrl');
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
                      if (isLoading || initialUrl.isEmpty)
                        Center(
                          child: Container(
                            width: 200,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.grey[300],

                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(
                                  color: Color(0xFF1A3C64),
                                ),
                                SizedBox(width: 20),
                                Text(
                                  'Please Wait...',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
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

      await _requestPermissions();
      Directory? directory = Directory('/storage/emulated/0/Download');
      if (!await directory.exists()) {
        directory = await getExternalStorageDirectory();
      }

      if (directory != null) {
        String timestamp =
        DateTime.now().toIso8601String().replaceAll(':', '-');
        String filePath = '${directory.path}/$timestamp-$fileName';

        print('Saving file to: $filePath');
        List<int> bytes = base64Decode(byteString);
        File savedFile = File(filePath);
        await savedFile.writeAsBytes(bytes);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File saved to: $filePath')),
        );

        OpenResult result = await OpenFile.open(filePath);
        if (result.type != ResultType.done) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open file')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not get directory path')),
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
    } else {
      if (await Permission.storage.request().isGranted ||
          await Permission.manageExternalStorage.request().isGranted) {
      }
    }
  }
}

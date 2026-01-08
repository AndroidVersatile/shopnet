import 'dart:convert';  // Base64 encoding/decoding
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart'; // Import shared_preferences

import '../login_screen.dart';

class ApiService {
  static const String baseUrl =
      'http://shopnet.versatileitsolution.com/ecommapi/api/home';
  final FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  // Keep login method static
  static Future<Map<String, dynamic>> login(String encodedUsername, String encodedPassword) async {
    // Decode username and password before sending them to the API
    String username = utf8.decode(base64Decode(encodedUsername));
    String password = utf8.decode(base64Decode(encodedPassword));

    final url = Uri.parse('$baseUrl/MemberLogin?username=$username&Password=$password');

    try {
      final response = await http.get(url);
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        // Check if the response data contains the success flag
        if (responseData['Success'] == true) {
          // Optionally, encode username and password if you need to save them securely
          String encodedUsername = base64Encode(utf8.encode(username));
          String encodedPassword = base64Encode(utf8.encode(password));

          // Save encoded username and password in SharedPreferences
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('encodedUsername', encodedUsername);
          await prefs.setString('encodedPassword', encodedPassword);

          print('Encoded Username: $encodedUsername');
          print('Encoded Password: $encodedPassword');

          return {
            'success': true,
            'data': responseData['data'],
            'message': 'Login Successful'
          };
        } else {
          // Handle invalid credentials
          return {
            'success': false,
            'message': responseData['StatusMessage'] ?? 'Invalid Login credentials'
          };
        }
      } else {
        // Handle server errors
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}'
        };
      }
    } catch (e) {
      // Handle any exceptions that may occur
      return {'success': false, 'message': 'An error occurred: $e'};
    }
  }





  // Fetch user details from SharedPreferences and try logging in with saved credentials
  Future<void> fetchUserDetails(BuildContext context) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final encodedUsername = prefs.getString('encodedUsername');
      final encodedPassword = prefs.getString('encodedPassword');

      if (encodedUsername != null && encodedPassword != null) {
        final result = await ApiService.login(encodedUsername, encodedPassword);

        if (result['success'] == true) {
          // Do something with the user data (e.g., update UI)
          showMessage(context, 'Login Successful');  // Show success message here
        } else {
          showMessage(context, result['message']);
        }
      } else {
        showMessage(context, "No saved credentials found.");
      }
    } catch (e) {
      showMessage(context, "Error: $e");
    }
  }

  // Logout method to clear saved credentials
  Future<void> logout(BuildContext context) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('encodedUsername');
    await prefs.remove('encodedPassword');

    // Navigate to Login screen after logout
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  // Show messages in the UI
  void showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange, // Set the background color to orange
      ),
    );
  }
}
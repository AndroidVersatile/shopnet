import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'API_SERVICES/api_service_screen.dart';
import 'shoping_screen.dart';
import 'web_view_download_test.dart';

class DashboardScreen extends StatefulWidget {
  final String firstName;
  final String idno;
  const DashboardScreen({Key? key, required this.firstName, required this.idno})
      : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentBannerIndex = 0;
  final InAppReview inAppReview = InAppReview.instance;
  final FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  final ApiService _apiService = ApiService();
  @override
  void initState() {
    super.initState();
    _fetchUserDetails();
  }

  void _fetchUserDetails() {
    _apiService.fetchUserDetails(context);
  }

  void _logout() {
    _apiService.logout(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: Colors.grey[200],
              child: ClipOval(
                child: Image.asset(
                  'assets/profile.png',
                  fit: BoxFit.cover,
                  width: 50,
                  height: 50,
                ),
              ),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, ${widget.firstName}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${widget.idno}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF1A3C64), // Dark Blue
                Color(0xFF0FC1B9), // Teal
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        toolbarHeight: 70,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 16),
            // Banner Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 160,
                  child: PageView.builder(
                    itemCount: 2,
                    onPageChanged: (index) {
                      setState(() {
                        _currentBannerIndex = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      List<String> images = [
                        'assets/slidefirst.jpg',
                        'assets/slidesecond.jpg',
                      ];

                      return Image.asset(
                        images[index],
                        fit: BoxFit.fill,
                        width: double.infinity,
                        height: double.infinity,
                      );
                    },
                  ),
                ),
              ),
            ),

            SizedBox(height: 12),
            // Dots Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (index) {
                return AnimatedContainer(
                  duration: Duration(milliseconds: 300),
                  margin: EdgeInsets.symmetric(horizontal: 4.0),
                  height: 8.0,
                  width: _currentBannerIndex == index ? 16.0 : 8.0,
                  decoration: BoxDecoration(
                    color: _currentBannerIndex == index
                        ? Colors.blue
                        : Colors.grey,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            SizedBox(height: 16),
            // Dashboard Options
            Column(
              children: [
                DashboardOption(
                  icon: Icons.dashboard,
                  title: 'Dashboard',
                  subtitle: 'Explore your dashboard',
                  color: Colors.blue[100],
                  iconColor: Colors.blue,
                  onTap: () {
                    // Navigator.push(
                    //   context,
                    //   MaterialPageRoute(
                    //       builder: (context) => WebviewDownloadTest()),
                    // );
                  },
                ),
                DashboardOption(
                  icon: Icons.shopping_cart,
                  title: 'Shop Now',
                  subtitle: 'Shop as your needs',
                  color: Colors.teal[100],
                  iconColor: Colors.teal,
                  onTap: () async {
                    // Fetch the encoded username and password from SharedPreferences
                    SharedPreferences prefs = await SharedPreferences.getInstance();
                    final encodedUsername = prefs.getString('encodedUsername');
                    final encodedPassword = prefs.getString('encodedPassword');

                    if (encodedUsername != null && encodedPassword != null) {
                      // Pass the encoded values directly to ShopingScreen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ShopingScreen(
                            username: encodedUsername,
                            password: encodedPassword,
                          ),
                        ),
                      );
                    } else {
                      // Handle case where credentials are not found
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('No saved credentials found.')),
                      );
                    }
                  },
                ),


                DashboardOption(
                  icon: Icons.share,
                  title: 'Share App',
                  subtitle: 'Share with your friends',
                  color: Colors.orange[100],
                  iconColor: Colors.orange,
                  onTap: _shareApp,
                ),
                DashboardOption(
                  icon: Icons.star_rate,
                  title: 'Rate Us',
                  subtitle: 'Rate our app',
                  color: Colors.green[100],
                  iconColor: Colors.green,
                  onTap: _rateUs,
                ),
                DashboardOption(
                  icon: Icons.login_outlined,
                  title: 'Logout',
                  subtitle: 'Logout to keep secure',
                  color: Colors.purple[100],
                  iconColor: Colors.purpleAccent,
                  onTap: _logout,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Share App method
  void _shareApp() {
    final String appLink =
        'https://play.google.com/store/apps/details?id=com.vpipl.krsmultipro&pcampaignid=web_share';
    Share.share('Check out this awesome app! $appLink');
  }

  // Rate Us method
  void _rateUs() async {
    if (await inAppReview.isAvailable()) {
      inAppReview.requestReview();
    } else {
      final String appLink =
          'https://play.google.com/store/apps/details?id=com.vpipl.krsmultipro&hl=en_IN';
      Share.share('Check out this awesome app! $appLink');
    }
  }
}

class DashboardOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? color;
  final Color? iconColor;
  final VoidCallback? onTap;

  const DashboardOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.color,
    this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Container(
          height: 90,
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                backgroundColor: iconColor?.withOpacity(0.2),
                radius: 28,
                child: Icon(icon, color: iconColor, size: 28),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios,
                  color: Colors.black.withOpacity(0.6)),
            ],
          ),
        ),
      ),
    );
  }
}

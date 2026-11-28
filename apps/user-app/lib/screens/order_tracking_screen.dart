import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main_navigation_screen.dart';
import '../services/order_service.dart';

class OrderTrackingScreen extends StatefulWidget {
  final Order? order;
  const OrderTrackingScreen({Key? key, this.order}) : super(key: key);

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = true;
  
  final LatLng _storeLocation = const LatLng(28.7041, 77.1025);
  final LatLng _homeLocation = const LatLng(28.7075, 77.0980);

  @override
  void initState() {
    super.initState();
    _fetchRoute();
  }

  Future<void> _fetchRoute() async {
    try {
      // OSRM expects coordinates in lon,lat order
      final String url = 'https://router.project-osrm.org/route/v1/driving/'
          '${_storeLocation.longitude},${_storeLocation.latitude};'
          '${_homeLocation.longitude},${_homeLocation.latitude}'
          '?geometries=geojson';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final geometry = data['routes'][0]['geometry'];
          final coordinates = geometry['coordinates'] as List;
          
          List<LatLng> points = coordinates.map((coord) {
            // GeoJSON coordinates are [longitude, latitude]
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();
          
          setState(() {
            _routePoints = points;
            _isLoadingRoute = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching route: $e');
      setState(() {
        _isLoadingRoute = false;
        // Fallback to straight line
        _routePoints = [_storeLocation, _homeLocation];
      });
    }
  }

  Future<void> _callPartner(String? phone) async {
    if (phone == null || phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery partner phone number is not available yet.')),
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Order>>(
      valueListenable: OrderService().orders,
      builder: (context, orders, _) {
        Order? liveOrder;
        if (widget.order != null) {
          for (final o in orders) {
            if (o.id == widget.order!.id) {
              liveOrder = o;
              break;
            }
          }
          liveOrder ??= widget.order;
        } else {
          for (final o in orders) {
            if (o.isActive) {
              liveOrder = o;
              break;
            }
          }
        }

        final headerTitle = liveOrder?.liveTitle ?? "Order Tracking";
        final headerSubtitle = liveOrder != null
            ? "#${liveOrder.orderNumber} • ${liveOrder.liveSubtitle}"
            : "Checking live order status...";
        final partnerName = liveOrder?.deliveryPartnerName?.trim();
        final hasPartner = partnerName != null && partnerName.isNotEmpty;
        final vehicleInfo = [
          liveOrder?.vehicleType,
          liveOrder?.vehicleNumber,
        ].where((e) => e != null && e.trim().isNotEmpty).join(' • ');
        final customerPoint = (liveOrder?.customerLat != null &&
                liveOrder?.customerLng != null &&
                liveOrder!.customerLat != 0 &&
                liveOrder.customerLng != 0)
            ? LatLng(liveOrder.customerLat!, liveOrder.customerLng!)
            : _homeLocation;

        return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF388E3C), // Dark green
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
                (route) => false,
              );
            }
          },
        ),
        title: Column(
          children: [
            Text(
              headerTitle,
              style: GoogleFonts.outfit(
                color: Colors.white.withOpacity(0.9),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              headerSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Live Map
            SizedBox(
              width: double.infinity,
              height: 250,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: customerPoint,
                  initialZoom: 15.0,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.blinkitclone',
                  ),
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routePoints.isEmpty 
                            ? [_storeLocation, customerPoint] 
                            : _routePoints,
                        color: Colors.blue.shade600,
                        strokeWidth: 4.0,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _storeLocation,
                        width: 40,
                        height: 40,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.black,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.motorcycle, color: Colors.green, size: 24),
                        ),
                      ),
                      Marker(
                        point: customerPoint,
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  // Live Order Summary Card
                  if (liveOrder != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.inventory_2_outlined, color: Colors.green.shade700),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Order #${liveOrder.orderNumber}",
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${liveOrder.itemsSummary} • ₹${liveOrder.total.toStringAsFixed(0)}",
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Delivery Partner Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: hasPartner ? Colors.green.shade50 : Colors.blue.shade50,
                              backgroundImage: (liveOrder?.deliveryPartnerPhoto != null &&
                                      liveOrder!.deliveryPartnerPhoto!.startsWith('http'))
                                  ? NetworkImage(liveOrder.deliveryPartnerPhoto!)
                                  : null,
                              child: (liveOrder?.deliveryPartnerPhoto == null ||
                                      !liveOrder!.deliveryPartnerPhoto!.startsWith('http'))
                                  ? Icon(
                                      hasPartner ? Icons.person : Icons.delivery_dining,
                                      color: hasPartner ? Colors.green.shade700 : Colors.blue.shade700,
                                      size: 28,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hasPartner
                                        ? "I'm $partnerName, your delivery partner"
                                        : "Finding your delivery partner...",
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15.5,
                                    ),
                                  ),
                                  if (hasPartner && vehicleInfo.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      vehicleInfo,
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (hasPartner)
                              InkWell(
                                onTap: () => _callPartner(liveOrder?.deliveryPartnerPhone),
                                borderRadius: BorderRadius.circular(24),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: const Icon(Icons.phone, color: Colors.green, size: 20),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            liveOrder?.liveSubtitle ?? "Preparing your order for dispatch.",
                            style: GoogleFonts.outfit(
                              color: Colors.green.shade700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Tipping Section
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Delivering happiness at your doorstep!",
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Thank them by leaving a tip",
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.delivery_dining, size: 40, color: Colors.orange.shade400),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildTipButton("😅 ₹20"),
                            _buildTipButton("🤩 ₹30", isMostTipped: true),
                            _buildTipButton("😍 ₹50"),
                            _buildTipButton("👏 Other"),
                          ],
                        ),
                        
                        const SizedBox(height: 20),
                        const Divider(),
                        const SizedBox(height: 12),
                        
                        Row(
                          children: [
                            const Icon(Icons.security, color: Colors.green),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Nilara Pure Water Hub",
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  Text(
                                    "Learn about delivery partner safety",
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right, color: Colors.grey),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Instructions Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.mic_none, color: Colors.grey),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Add delivery instructions",
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                "Help your delivery partner reach you faster",
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.expand_less, color: Colors.grey),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _buildTipButton(String text, {bool isMostTipped = false}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            text,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        if (isMostTipped) ...[
          const SizedBox(height: 4),
          Text(
            "MOST TIPPED",
            style: GoogleFonts.outfit(
              color: Colors.green,
              fontSize: 8,
              fontWeight: FontWeight.bold,
            ),
          )
        ]
      ],
    );
  }
}

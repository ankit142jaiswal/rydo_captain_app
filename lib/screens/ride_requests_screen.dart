import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/driver_service.dart';
import '../utils/app_colors.dart';

class RideRequestsScreen extends StatefulWidget {
  const RideRequestsScreen({super.key});

  @override
  State<RideRequestsScreen> createState() => _RideRequestsScreenState();
}

class _RideRequestsScreenState extends State<RideRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DriverService>(context, listen: false).fetchRideRequests();
    });
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'requested': return AppColors.requested;
      case 'accepted':  return AppColors.accepted;
      case 'arrived':   return AppColors.arrived;
      case 'started':   return AppColors.arrived;
      case 'completed': return AppColors.completed;
      case 'cancelled': return AppColors.cancelled;
      default: return AppColors.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ride Requests')),
      body: Consumer<DriverService>(
        builder: (context, driverService, child) {
          if (driverService.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final rides = driverService.rideRequests;
          if (rides.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.directions_car_outlined, size: 64, color: AppColors.outlineVariant),
                  const SizedBox(height: 12),
                  const Text('No ride requests yet',
                      style: TextStyle(color: AppColors.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Refresh'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => driverService.fetchRideRequests(),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => driverService.fetchRideRequests(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rides.length,
              itemBuilder: (context, index) {
                final ride = rides[index];
                final status = ride['status'] ?? 'requested';
                final rideId = ride['rideId'] ?? '';
                final fare = ride['fare']?['total'] ?? 0;
                final pickup = ride['pickup']?['address'] ?? 'N/A';
                final destination = ride['destination']?['address'] ?? 'N/A';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              ride['serviceType'] ?? 'Ride',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Chip(
                              label: Text(
                                status,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12),
                              ),
                              backgroundColor: _statusColor(status),
                              padding: EdgeInsets.zero,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.my_location, size: 16, color: AppColors.success),
                            const SizedBox(width: 6),
                            Expanded(child: Text(pickup)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on, size: 16, color: AppColors.cancelled),
                            const SizedBox(width: 6),
                            Expanded(child: Text(destination)),
                          ],
                        ),
                        if (ride['returnTrip']?['enabled'] == true) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.u_turn_left_rounded, size: 16, color: AppColors.dark),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Return ride: wait ${ride['returnTrip']['waitMinutes']} min at drop, then back to pickup',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '₹${(fare is num ? fare : num.tryParse('$fare') ?? 0).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            _buildAction(context, driverService, rideId, status),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildAction(BuildContext context, DriverService service,
      String rideId, String status) {
    if (status == 'requested') {
      return ElevatedButton(
        onPressed: () async {
          final ok = await service.acceptRide(rideId);
          if (!ok && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Could not accept ride. It may already be taken.')));
          }
        },
        child: const Text('Accept'),
      );
    } else if (status == 'accepted') {
      return ElevatedButton(
        onPressed: () => _updateStatus(context, service, rideId, 'arrived'),
        child: const Text('Arrived'),
      );
    } else if (status == 'arrived') {
      return ElevatedButton(
        onPressed: () => _startWithOtp(context, service, rideId),
        child: const Text('Start'),
      );
    } else if (status == 'started') {
      return ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.success,
          foregroundColor: Colors.white,
        ),
        onPressed: () => _updateStatus(context, service, rideId, 'completed'),
        child: const Text('Complete'),
      );
    }
    return const SizedBox.shrink();
  }

  Future<void> _updateStatus(BuildContext context, DriverService service,
      String rideId, String status) async {
    final ok = await service.updateRideStatus(rideId, status);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(service.lastStatusError ?? 'Failed to update ride')));
    }
  }

  /// Asks the captain for the customer's 4-digit ride OTP, then starts the trip.
  Future<void> _startWithOtp(BuildContext context, DriverService service, String rideId) async {
    final controller = TextEditingController();
    String? error;
    bool submitting = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Enter ride OTP'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Ask the customer for their 4-digit ride OTP.'),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 12),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(counterText: '', errorText: error, hintText: '••••'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final otp = controller.text.trim();
                      if (otp.length != 4) {
                        setDialog(() => error = 'Enter all 4 digits');
                        return;
                      }
                      setDialog(() {
                        submitting = true;
                        error = null;
                      });
                      final ok = await service.updateRideStatus(rideId, 'started', otp: otp);
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.pop(ctx);
                      } else {
                        setDialog(() {
                          submitting = false;
                          error = service.lastStatusError ?? 'Incorrect OTP';
                        });
                      }
                    },
              child: Text(submitting ? 'Verifying...' : 'Start Ride'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }
}

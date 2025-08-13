import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:odoo_pos/core/providers/app_providers.dart';
import 'package:odoo_pos/core/theme/app_theme.dart';
import 'package:odoo_pos/core/services/odoo_service.dart';
import 'package:odoo_pos/core/models/odoo_models.dart';
import 'package:odoo_pos/features/pos/presentation/screens/main_pos_screen.dart';

class PosConfigScreen extends StatefulWidget {
  const PosConfigScreen({super.key});

  @override
  State<PosConfigScreen> createState() => _PosConfigScreenState();
}

class _PosConfigScreenState extends State<PosConfigScreen> {
  final OdooService _odooService = OdooService();
  List<OdooPosConfig> _posConfigs = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Check if service is initialized before loading data
    if (_odooService.isInitialized) {
      _loadPosConfigurations();
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Service not initialized. Please go back to login.';
      });
    }
  }

  Future<void> _loadPosConfigurations() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // Debug: Print service state
      print('POS Config Screen - Service state: ${_odooService.debugInfo}');

      final result = await _odooService.getPosConfigurations();
      
      if (mounted) {
        if (result.success) {
          final List<dynamic> data = result.data;
          _posConfigs = data.map((json) => OdooPosConfig.fromJson(json)).toList();
          print('Successfully loaded ${_posConfigs.length} POS configurations');
        } else {
          _errorMessage = result.error ?? 'Failed to load POS configurations';
          print('Failed to load POS configurations: ${result.error}');
        }
      }
    } catch (e) {
      if (mounted) {
        _errorMessage = 'Error: ${e.toString()}';
        print('Exception loading POS configurations: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectPosConfig(OdooPosConfig config) async {
    try {
      setState(() { _isLoading = true; });
      // TODO: Check if POS session is open or create new one
      // For now, navigate directly to main POS screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MainPosScreen(posConfig: config),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) { setState(() { _isLoading = false; }); }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select POS Configuration'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadPosConfigurations,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              _odooService.logout();
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: AppTheme.errorColor,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppTheme.errorColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      // Debug information
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Debug Information:',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Base URL: ${_odooService.isInitialized ? _odooService.baseUrl : 'Not initialized'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Database: ${_odooService.isInitialized ? _odooService.database : 'Not initialized'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Authenticated: ${_odooService.isAuthenticated}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: _odooService.isAuthenticated ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_odooService.sessionId != null)
                              Text(
                                'Session ID: ${_odooService.sessionId!.substring(0, 8)}...',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (_odooService.userId != null)
                              Text(
                                'User ID: ${_odooService.userId}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadPosConfigurations,
                        child: const Text('Retry'),
                      ),
                      if (!_odooService.isInitialized) ...[
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text('Back to Login'),
                        ),
                      ],
                    ],
                  ),
                )
              : _posConfigs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.point_of_sale_outlined,
                            size: 64,
                            color: AppTheme.textSecondaryColor,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No POS configurations found',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: AppTheme.textSecondaryColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Please create a POS configuration in Odoo first',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondaryColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _posConfigs.length,
                      itemBuilder: (context, index) {
                        final config = _posConfigs[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.primaryColor,
                              child: Icon(
                                Icons.point_of_sale,
                                color: Colors.white,
                              ),
                            ),
                            title: Text(
                              config.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('ID: ${config.id}'),
                                Text('Name: ${config.name}'),
                              ],
                            ),
                            trailing: Icon(
                              Icons.arrow_forward_ios,
                              color: AppTheme.textSecondaryColor,
                            ),
                            onTap: () => _selectPosConfig(config),
                          ),
                        );
                      },
                    ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'core/supabase_client_config.dart';
import 'widgets/carousel_cultivos.dart';
import 'widgets/ubicaciones_dashboard.dart';
import 'widgets/produccion_activa_panel.dart';
import 'screens/seleccionar_ciclo_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseClientConfig.initialize();
  runApp(const HuertPlanApp());
}

class HuertPlanApp extends StatelessWidget {
  const HuertPlanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HuertPlan',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF010C08),
        fontFamily: 'Roboto', // Ideally you would add an asset font here like Inter
        useMaterial3: true,
      ),
      home: const MainDashboardScreen(),
    );
  }
}

class MainDashboardScreen extends StatelessWidget {
  const MainDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
                // Header Profile
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Color(0xFF00E676), Color(0x3300E676)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: Color(0xFF0A1F17),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(LucideIcons.user, color: Color(0xFF00E676), size: 20),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Hola Alberto 👋',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text.rich(
                                TextSpan(
                                  text: 'hoy en ',
                                  style: TextStyle(color: Colors.white54, fontSize: 12),
                                  children: [
                                    TextSpan(
                                      text: 'tu huerto ',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                                    ),
                                    TextSpan(text: 'hace buen clima'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A1F17),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.05)),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(LucideIcons.bell, color: Colors.white70, size: 18),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00E676),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFF0A1F17), width: 1.5),
                                ),
                              ),
                            )
                          ],
                        ),
                      )
                    ],
                  ),
                ),

                // Alert Banner
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 4.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Color(0xFF00E676).withOpacity(0.1),
                      border: Border.all(color: Color(0xFF00E676).withOpacity(0.2)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Es buen momento para empezar nuevos semilleros.',
                      style: TextStyle(
                        color: Color(0xFF00E676),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

                const CarouselCultivos(),
                const UbicacionesDashboard(),

                // Producción Activa Section
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                  child: const Text(
                    'Producción Actual',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                
                const ProduccionActivaPanel(),

                // Registrar Cosecha Section
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF00E676).withOpacity(0.05),
                          const Color(0xFF0A1F17),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF00E676).withOpacity(0.15)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                '¿Has recolectado algo hoy?',
                                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Registra tus pesajes ahora.',
                                style: TextStyle(color: Colors.white38, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const SeleccionarCicloScreen()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00E676),
                            foregroundColor: const Color(0xFF010C08),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.add, size: 16),
                              SizedBox(width: 4),
                              Text('Registrar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

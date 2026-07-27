import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../app/theme/app_theme.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  bool _minTimePassed = false;
  bool _didNavigate = false;
  late final AnimationController _barCtrl;
  late final AnimationController _fadeCtrl;
  late final Animation<double> _barAnim;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();

    // Barra de progreso — loop infinito (igual que flowbar CSS)
    _barCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _barAnim = Tween<double>(begin: -1.0, end: 4.0).animate(
      CurvedAnimation(parent: _barCtrl, curve: Curves.easeInOut),
    );

    // Fade-in del contenido
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(_fadeAnim);

    _fadeCtrl.forward();

    // Mínimo 1.8s de animación antes de navegar
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      _minTimePassed = true;
      _tryNavigate();
    });
  }

  void _tryNavigate() {
    if (_didNavigate || !mounted || !_minTimePassed) return;
    final auth = ref.read(authProvider);
    if (auth.isLoading) return; // esperar que _init() termine
    _didNavigate = true;
    context.go('/auth'); // el router redirige a /home si ya está autenticado
  }

  @override
  void dispose() {
    _barCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Navigate as soon as auth finishes loading (and min animation time passed)
    ref.listen<AuthState>(authProvider, (_, next) {
      if (!next.isLoading) _tryNavigate();
    });

    final jc = context.jc;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF1E1A15),
                    const Color(0xFF2A241C),
                    const Color(0xFF332B22),
                  ]
                : [
                    const Color(0xFFF5F0E8),
                    const Color(0xFFEDE8DF),
                    const Color(0xFFE6E0D4),
                  ],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 28,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Nombre de la app
                  Text(
                    'Cursor',
                    style: GoogleFonts.dmSerifDisplay(
                      color: jc.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Subtítulo monoespaciado
                  Text(
                    'Conectando con la base de datos...',
                    style: GoogleFonts.dmMono(
                      color: jc.textMuted,
                      fontSize: 12,
                      letterSpacing: 1.0,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Barra animada (equivalente a flowbar CSS)
                  SizedBox(
                    width: 140,
                    height: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Stack(
                        children: [
                          // Track
                          Container(color: jc.bgElevated),
                          // Thumb animado
                          AnimatedBuilder(
                            animation: _barAnim,
                            builder: (context, _) {
                              final pct = _barAnim.value;
                              return FractionallySizedBox(
                                widthFactor: 1.0,
                                child: Transform.translate(
                                  offset: Offset(140 * pct * 0.4, 0),
                                  child: FractionallySizedBox(
                                    widthFactor: 0.4,
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: jc.accent,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'home_screen.dart';
import '../providers/settings_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPageData> _pages = [
    OnboardingPageData(
      title: 'Bienvenido a Audvex',
      description: 'Tu música favorita, organizada y optimizada para la mejor experiencia auditiva.',
      icon: Icons.library_music_rounded,
    ),
    OnboardingPageData(
      title: 'Librería Inteligente',
      description: 'Explora tu música por carpetas, artistas o álbumes con navegación fluida.',
      icon: Icons.folder_copy_rounded,
    ),
    OnboardingPageData(
      title: 'Ecualizador Maestro',
      description: 'Personaliza cada detalle del sonido con nuestro ecualizador de alta precisión.',
      icon: Icons.equalizer_rounded,
    ),
    OnboardingPageData(
      title: 'Letras y Metadatos',
      description: 'Descarga automáticamente portadas y letras para mantener tu colección impecable.',
      icon: Icons.auto_fix_high_rounded,
    ),
    OnboardingPageData(
      title: '¿Listo para empezar?',
      description: 'Sumérgete en la mejor experiencia musical ahora mismo.',
      icon: Icons.play_circle_filled_rounded,
      isLast: true,
    ),
  ];

  void _onFinish() {
    context.read<SettingsProvider>().completeOnboarding();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Image with Gradient Overlay
          Positioned.fill(
            child: Image.asset(
              'assets/images/onboarding_bg.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.3),
                    Colors.black.withValues(alpha: 0.8),
                    Colors.black,
                  ],
                ),
              ),
            ),
          ),

          // Content
          Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemCount: _pages.length,
                  itemBuilder: (context, index) {
                    final page = _pages[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(30),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              page.icon,
                              size: 100,
                              color: Colors.white,
                            ),
                          )
                          .animate(key: ValueKey('icon_$index'))
                          .scale(duration: 600.ms, curve: Curves.easeOutBack)
                          .fadeIn(),
                          
                          const SizedBox(height: 40),
                          
                          Text(
                            page.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 1.2,
                            ),
                          )
                          .animate(key: ValueKey('title_$index'))
                          .slideY(begin: 0.2, end: 0, duration: 500.ms)
                          .fadeIn(),
                          
                          const SizedBox(height: 20),
                          
                          Text(
                            page.description,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.white.withValues(alpha: 0.7),
                              height: 1.5,
                            ),
                          )
                          .animate(key: ValueKey('desc_$index'))
                          .fadeIn(delay: 200.ms),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Bottom Controls
              Padding(
                padding: const EdgeInsets.all(40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Indicator
                    Row(
                      children: List.generate(
                        _pages.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.only(right: 8),
                          height: 8,
                          width: _currentPage == index ? 24 : 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: _currentPage == index
                                ? Theme.of(context).colorScheme.primary
                                : Colors.white24,
                          ),
                        ),
                      ),
                    ),

                    // Navigation Button
                    ElevatedButton(
                      onPressed: () {
                        if (_currentPage < _pages.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          _onFinish();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        _currentPage == _pages.length - 1 ? 'COMENZAR' : 'SIGUIENTE',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ).animate().fadeIn(delay: 400.ms).scale(delay: 400.ms),
                  ],
                ),
              ),
            ],
          ),
          
          // Skip button
          if (_currentPage < _pages.length - 1)
            Positioned(
              top: 50,
              right: 20,
              child: TextButton(
                onPressed: _onFinish,
                child: const Text(
                  'SALTAR',
                  style: TextStyle(
                    color: Colors.white54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ).animate().fadeIn(),
        ],
      ),
    );
  }
}

class OnboardingPageData {
  final String title;
  final String description;
  final IconData icon;
  final bool isLast;

  OnboardingPageData({
    required this.title,
    required this.description,
    required this.icon,
    this.isLast = false,
  });
}

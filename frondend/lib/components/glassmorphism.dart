import 'dart:ui';
import 'package:flutter/material.dart';

// -----------------------------------------------------------------------------
// Global Gradients (The unified color theme)
// -----------------------------------------------------------------------------
class AppAppearance {
  static LinearGradient primaryBackground(BuildContext context) {
    // We use Theme.of(context).brightness directly for reactivity
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (isDark) {
      return const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0F172A), // Slate 900 (Very dark blue-gray)
          Color(0xFF1E1B4B), // Indigo 950 (Very deep purple)
          Color(0xFF020617), // Blackish blue
        ],
      );
    }
    
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFF3E5F5), // subtle purple
        Color(0xFFE8EAF6), // subtle indigo
        Color(0xFFE0F7FA), // subtle cyan
      ],
    );
  }

  static const LinearGradient primaryBrandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
  );
}

// -----------------------------------------------------------------------------
// Component: GlassBackground wrapper for scaffold body
// -----------------------------------------------------------------------------
class GlassScaffoldBackground extends StatelessWidget {
  final Widget child;
  const GlassScaffoldBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // Ambient drifting bubbles for premium feel
          const Positioned.fill(child: _FloatingAmbientBackground()),
          
          // Original background layers
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF1E293B).withOpacity(0.5), const Color(0xFF0F172A).withOpacity(0.5)]
                      : [const Color(0xFFEEF2FF).withOpacity(0.5), const Color(0xFFE0E7FF).withOpacity(0.5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _FloatingAmbientBackground extends StatefulWidget {
  const _FloatingAmbientBackground();

  @override
  State<_FloatingAmbientBackground> createState() => _FloatingAmbientBackgroundState();
}

class _FloatingAmbientBackgroundState extends State<_FloatingAmbientBackground> with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<Offset>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(5, (index) => AnimationController(
      duration: Duration(seconds: 15 + index * 5),
      vsync: this,
    )..repeat(reverse: true));

    _animations = _controllers.map((controller) {
      return Tween<Offset>(
        begin: Offset(-0.2 + (0.1 * _controllers.indexOf(controller)), -0.2),
        end: Offset(0.2 + (0.1 * _controllers.indexOf(controller)), 0.2),
      ).animate(CurvedAnimation(parent: controller, curve: Curves.easeInOut));
    }).toList();
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? Colors.indigo[800]! : Colors.indigo[100]!;

    return Stack(
      children: List.generate(5, (index) {
        return AnimatedBuilder(
          animation: _animations[index],
          builder: (context, child) {
            return Positioned(
              left: (index * 100).toDouble() + (_animations[index].value.dx * 100),
              top: (200 + index * 80).toDouble() + (_animations[index].value.dy * 100),
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withOpacity(isDark ? 0.08 : 0.4),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                  child: Container(color: Colors.transparent),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}


// -----------------------------------------------------------------------------
// Component: GlassCard
// -----------------------------------------------------------------------------
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  
  const GlassCard({
    super.key, 
    required this.child, 
    this.padding = const EdgeInsets.all(20),
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color baseColor = isDark ? Colors.black : Colors.white;

    return Container(
      margin: margin,
      child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: isDark 
                ? Colors.white.withOpacity(0.05) 
                : Colors.white.withOpacity(0.2), // Base transclucent color
            gradient: LinearGradient(
              colors: [
                baseColor.withOpacity(isDark ? 0.3 : 0.6),
                baseColor.withOpacity(isDark ? 0.1 : 0.3),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(isDark ? 0.1 : 0.5), width: 1.5),
            boxShadow: [
              if (!isDark)
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                spreadRadius: -5,
              ),
            ],
          ),
          child: child,
        ),
      ),
    ),);
  }
}

class GlassCardInteractive extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  
  const GlassCardInteractive({super.key, required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(child: child),
    );
  }
}

// -----------------------------------------------------------------------------
// Component: Staggered Fade In Animation
// -----------------------------------------------------------------------------
class StaggeredFadeIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  
  const StaggeredFadeIn({super.key, required this.child, required this.delay});

  @override
  State<StaggeredFadeIn> createState() => _StaggeredFadeInState();
}

class _StaggeredFadeInState extends State<StaggeredFadeIn> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _offset = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    Future.delayed(widget.delay, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: widget.child,
      ),
    );
  }
}

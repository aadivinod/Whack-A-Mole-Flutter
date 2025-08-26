import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

// 👉 adjust if your files live elsewhere
const String kMoleAsset = 'assets/images/mole_up.png';
const String kHoleAsset = 'assets/images/hole.png';

class GameScreen extends StatefulWidget {
  @override
  _GameScreenState createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int moleIndex = -1; // which block has mole
  int score = 0;
  int totalMolesAppeared = 0;
  int molesHit = 0;

  Timer? gameTimer;
  Timer? moleTimer;
  Timer? hitFlashTimer;

  static const int kGameSeconds = 30;
  int timeLeft = kGameSeconds;

  int? hitIndex; // cell briefly flashed on a successful hit

  @override
  void initState() {
    super.initState();
    startGame();
  }

  void startGame() {
    score = 0;
    molesHit = 0;
    totalMolesAppeared = 0;
    timeLeft = kGameSeconds;
    moleIndex = -1;
    hitIndex = null;

    gameTimer?.cancel();
    moleTimer?.cancel();
    hitFlashTimer?.cancel();

    gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => timeLeft--);
      if (timeLeft <= 0) _endGame();
    });

    // new mole every second; keep it snappy but readable
    moleTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _showRandomMole();
    });
  }

  void _showRandomMole() {
    if (!mounted) return;
    setState(() {
      moleIndex = Random().nextInt(9);
      totalMolesAppeared++;
      hitIndex = null;
    });
  }

  void _hitMole(int index) {
    if (index == moleIndex) {
      setState(() {
        score++;
        molesHit++;
        hitIndex = index;
        moleIndex = -1; // hide after hit
      });
      hitFlashTimer?.cancel();
      hitFlashTimer = Timer(const Duration(milliseconds: 160), () {
        if (!mounted) return;
        setState(() => hitIndex = null);
      });
    }
  }

  void _endGame() {
    gameTimer?.cancel();
    moleTimer?.cancel();
    hitFlashTimer?.cancel();
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Game Over"),
        content: Text(
          "Score: $score\nMoles Hit: $molesHit\nTotal Moles Appeared: $totalMolesAppeared",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // close dialog
              Navigator.of(context).pop(); // back to Home
            },
            child: const Text("Home"),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // close dialog
              startGame();                  // restart
            },
            child: const Text("Restart"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    moleTimer?.cancel();
    hitFlashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final borderColor = Colors.grey.shade300;

    return Scaffold(
      backgroundColor: const Color(0xFFF6FBF5), // very light green tint
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 0,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, anim) =>
              FadeTransition(opacity: anim, child: child),
          child: Text(
            "Score: $score",
            key: ValueKey(score),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: timeLeft / kGameSeconds,
                  minHeight: 10,
                  backgroundColor: Colors.grey.shade300,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Time Left: $timeLeft s",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 16),

            // —— bordered grid in a subtle "card" ——
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360, maxHeight: 420),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: AspectRatio(
                      aspectRatio: 1, // perfect square grid
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: 9,
                        itemBuilder: (context, index) {
                          final isMoleVisible = index == moleIndex;

                          return GestureDetector(
                            onTap: () => _hitMole(index),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: borderColor, width: 1),
                              ),
                              clipBehavior: Clip.hardEdge, // make child respect radius
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  // swap images with a soft pop animation
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 160),
                                    switchInCurve: Curves.easeOutBack,
                                    switchOutCurve: Curves.easeIn,
                                    transitionBuilder: (child, anim) => FadeTransition(
                                      opacity: anim,
                                      child: ScaleTransition(
                                        scale: Tween<double>(begin: 0.9, end: 1.0)
                                            .animate(anim),
                                        child: child,
                                      ),
                                    ),
                                    child: isMoleVisible
                                        ? Image.asset(
                                      kMoleAsset,
                                      key: ValueKey('mole-$index'),
                                      fit: BoxFit.cover,
                                    )
                                        : Image.asset(
                                      kHoleAsset,
                                      key: ValueKey('hole-$index'),
                                      fit: BoxFit.cover,
                                    ),
                                  ),

                                  // thin inner border overlay (subtle)
                                  IgnorePointer(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.12),
                                          width: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),

                                  // brief hit flash
                                  if (hitIndex == index)
                                    AnimatedOpacity(
                                      opacity: 1,
                                      duration: const Duration(milliseconds: 60),
                                      child: Container(
                                        color: Colors.white.withOpacity(0.35),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

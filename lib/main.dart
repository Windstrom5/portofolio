import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

import 'model/resume_generator.dart';
import 'model/portfolio_generator.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:project_test/widget/crt_overlay.dart';
import 'package:project_test/widget/ai_chat_panel.dart';
import 'package:project_test/widget/news_sidebar_widget.dart';
import 'package:project_test/widget/premier_league_table.dart';
import 'package:project_test/widget/Loader_Gate.dart';
import '../model/chat_message.dart';
import 'package:project_test/widget/vrm_maid_view.dart';
import 'dart:async'; // For clock
import 'dart:math';
import 'dart:convert'; // jsonDecode
import 'package:http/http.dart' as http; // Open-Meteo API calls
import 'utils/web_utils.dart';
import '../llm/llm_service.dart';
import 'llm/model_config.dart';
import 'widget/poker.dart';
import 'widget/chess_game.dart';
import 'widget/discord_activity_widget.dart';
import 'model/work_experience_model.dart';
import 'model/project_model.dart';
import 'model/cv_models.dart';
import 'widget/sakura_particles.dart';
import 'widget/spotify_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'widget/tech_marquee.dart';
import 'widget/project_store.dart';
import 'widget/vn_dialogue_bubble.dart';
import 'widget/image_processor.dart';
import 'widget/faraway_game.dart';
import 'widget/minesweeper_app.dart';
import 'widget/linux_context_menu.dart';
import 'widget/gaming_showcase_widget.dart';
import 'widget/project_library_widget.dart';
import 'game/eldritch_query_game.dart';
import 'widget/neon_racer_game.dart';
import 'widget/void_rpg_game.dart';
import 'widget/doom_game.dart';
import 'widget/hacker_tycoon_game.dart';
import 'package:universal_html/html.dart' as html;

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(1440, 900),
      builder: (_, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            // Set global font to a Monospace font for that Linux feel
            textTheme: GoogleFonts.jetBrainsMonoTextTheme(),
            scaffoldBackgroundColor:
                const Color(0xFF282a36), // Dracula Theme BG
          ),
          home: const LoaderGate(),
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class ActiveWindow {
  final int id;
  final String title;
  final IconData icon;

  ActiveWindow({
    required this.id,
    required this.title,
    required this.icon,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActiveWindow &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

Widget _systemInfoChip(IconData icon, String label) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
    decoration: BoxDecoration(
      color: Colors.grey.shade900,
      borderRadius: BorderRadius.circular(4.r),
      border: Border.all(color: Colors.grey.shade700),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14.sp, color: Color(0xFF50FA7B)),
        SizedBox(width: 6.w),
        Text(label, style: TextStyle(fontSize: 12.sp, color: Colors.white70)),
      ],
    ),
  );
}

// ─── Window System Data Model ───────────────────────────────
class WindowInstance {
  final int id; // Corresponds to _selectedIndex values
  final String title;
  Offset position;
  bool isMaximized;
  bool isMinimized;

  WindowInstance({
    required this.id,
    required this.title,
    this.position = const Offset(100, 100),
    this.isMaximized = false,
    this.isMinimized = false,
  });
}

class _HomePageState extends State<HomePage> {
  List<ChatMessage> chatHistory = [];
  int _selectedIndex = -1;
  final List<WindowInstance> _openWindows = []; // Stack of active windows
  String _currentTime = "";
  List<String> additionalTerminalOutput = [];
  final TextEditingController _terminalController = TextEditingController();
  bool _llmLoading = false;
  int _llmProgress = 0;
  late DateTime _appStartTime;
  String _weatherTemp = "—";
  String _weatherIcon = "🌤️";

  bool _discordMinimized = true;
  String _weatherDesc = "Loading...";
  String _locationText = "Detecting...";

  // Unified Dialogue State
  String _globalDialogueJp = "";
  String? _globalDialogueEn;
  bool _isGlobalSpeaking = false;
  Timer? _dialogueFadeTimer;
  int _cpuCores = 0;
  double _ramGb = 0.0;
  int _fakeCpuLoad = 35; // we'll animate it a bit
  Timer? _cpuLoadTimer; // Timer reference for proper disposal


  bool _showSpotify = false;
  bool _isAiChatOpen = false;
  Timer? _typingTimer;
  bool _showPatEffect = false;
  int _visitorCount = 0;
  Timer? _visitorTimer;

  // VRM voice control state (managed in main.dart, outside IgnorePointer)
  bool _isVrmMuted = false;
  bool _isVrmMicActive = false;
  Timer? _idleTimer;
  DateTime? _lastBlockingSpeechTime;
  bool _isVrmBlocked = false;
  
  // Play Time Tracking
  final Map<int, int> _playTimeSeconds = {};
  final Map<int, DateTime> _startTimes = {};

  // Context Menu State
  Offset? _contextMenuPosition;

  void _showContextMenu(Offset position) {
    setState(() {
      _contextMenuPosition = position;
    });
  }

  void _hideContextMenu() {
    if (_contextMenuPosition != null) {
      setState(() {
        _contextMenuPosition = null;
      });
    }
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'terminal':
        _terminalFocusNode.requestFocus();
        break;
      case 'profile':
        setState(() => _selectedIndex = 4);
        break;
      case 'projects':
        setState(() => _selectedIndex = 1);
        break;
      case 'mute':
        setState(() => _isVrmMuted = !_isVrmMuted);
        break;
      case 'sysinfo':
        _processCommand('neofetch');
        break;
      case 'refresh':
        _loadRealWeather();
        break;
    }
  }

  final FocusNode _terminalFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadRealWeather();
    _appStartTime = DateTime.now();
    _updateTime();
    _cpuCores = WebUtils.hardwareConcurrency;
    _ramGb = double.tryParse(WebUtils.deviceMemory) ?? 8.0;

    _terminalController.addListener(() {
      if (_terminalController.text.isNotEmpty) {
        _vrmController.setActivity('typing');
        _typingTimer?.cancel();
        _typingTimer = Timer(const Duration(milliseconds: 1500), () {
          _vrmController.setActivity('idle');
        });
      }
    });

// In initState(), after other timers:
    _cpuLoadTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _fakeCpuLoad = 30 + Random().nextInt(21); // Varies 30-50%
      });
    });

    // Visitor counter - starts at random base, increments randomly
    _visitorCount = 1247 + Random().nextInt(300);
    _visitorTimer = Timer.periodic(const Duration(seconds: 8), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _visitorCount += 1 + Random().nextInt(3);
      });
    });

    // Disable Default browser context menu for Web
    if (kIsWeb) {
      html.document.onContextMenu.listen((event) => event.preventDefault());
    }
    _loadPlayTime();
    _vrmController.onSpeakHook = _updateGlobalDialogue;
  }

  void _loadPlayTime() {
    try {
      final saved = html.window.localStorage['play_time_cache'];
      if (saved != null) {
        final Map<String, dynamic> decoded = jsonDecode(saved);
        decoded.forEach((key, value) {
          _playTimeSeconds[int.parse(key)] = value as int;
        });
      }
    } catch (e) {
      debugPrint("Error loading play time: $e");
    }
  }

  void _savePlayTime() {
    try {
      final Map<String, int> encoded = {};
      _playTimeSeconds.forEach((key, value) {
        encoded[key.toString()] = value;
      });
      html.window.localStorage['play_time_cache'] = jsonEncode(encoded);
    } catch (e) {
      debugPrint("Error saving play time: $e");
    }
  }

  @override
  void dispose() {
    _cpuLoadTimer?.cancel();
    _typingTimer?.cancel();
    _visitorTimer?.cancel();
    _idleTimer?.cancel();
    _idleTimer?.cancel();
    _terminalController.dispose();
    _terminalFocusNode.dispose();
    _terminalScrollController.dispose();
    super.dispose();
  }

  final ScrollController _terminalScrollController = ScrollController();
  final VrmController _vrmController = VrmController();
  void _scrollToBottom() {
    if (!_terminalScrollController.hasClients) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _terminalScrollController.animateTo(
        _terminalScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  // ═══════════════════════════════════════════
  // VRM IDLE BEHAVIOR & AI GREETING
  // ═══════════════════════════════════════════

  void _startIdleBehavior() {
    _resetIdleTimer();
  }

  Future<void> _generateAiGreeting() async {
    try {
      final greeting = await LlmService.ask(
        'The visitor just opened the portfolio website. Give a short, cute greeting as Sakura the maid. Keep it to 1-2 sentences max.',
      );
      if (mounted && greeting.isNotEmpty) {
        _vrmController.speak('', english: greeting, emotion: 'joy');
      }
    } catch (_) {
      // Fallback to static greeting if AI fails
      _vrmController.speak(
        "システム起動完了！ようこそ、お客様！♡",
        english: "System initialized. Welcome, Visitor! ♡",
        emotion: 'joy',
      );
    }
  }

  Future<void> _generateIdleChatter() async {
    try {
      final idlePrompts = [
        'Say something cute and short while waiting for the visitor to interact. 1 sentence max.',
        'The visitor seems idle. Give a tiny playful comment to get their attention. 1 sentence.',
        'Mention one of Master Angga\'s projects briefly and cutely. 1 sentence max.',
        'Hum or make a cute idle sound/comment. Very short, 1 sentence.',
      ];
      final prompt = idlePrompts[Random().nextInt(idlePrompts.length)];
      final reply = await LlmService.ask(prompt);
      if (mounted && reply.isNotEmpty && !_isAiChatOpen) {
        // Random idle animation
        final animations = ['wave', 'idle'];
        final anim = animations[Random().nextInt(animations.length)];
        if (anim == 'wave') _vrmController.wave();
        _vrmController.speak('', english: reply, emotion: 'neutral');
      }
    } catch (_) {
      // Silently fail — idle chatter is non-critical
    }
  }

  Widget _buildVnTrayIcon({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
    required bool isActive,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isActive ? color.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.8),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
          border: Border.all(
            color: isActive ? color : color.withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 12,
                  ),
                ]
              : [],
        ),
        child: Icon(
          icon,
          color: isActive ? Colors.white : color.withOpacity(0.8),
          size: 18,
        ),
      ),
    );
  }


  Future<void> _loadRealWeather() async {
    if (!kIsWeb) {
      if (mounted) {
        setState(() {
          _weatherDesc = "Web only";
          _locationText = "N/A";
        });
      }
      return;
    }

    int retryCount = 0;
    const int maxRetries = 3;
    bool success = false;

    while (retryCount < maxRetries && !success) {
      try {
        final url = 'https://wttr.in?format=j1';
        await _fetchAndParseWttr(url);
        success = true;
      } catch (e) {
        retryCount++;
        print('Weather API attempt $retryCount failed: $e');
        if (retryCount < maxRetries) {
          // Exponential backoff: 1s, 2s, 4s...
          await Future.delayed(Duration(seconds: 1 * (1 << (retryCount - 1))));
        } else {
          // Final fallback
          try {
            final fallbackUrl = 'https://wttr.in/Yogyakarta?format=j1';
            await _fetchAndParseWttr(fallbackUrl);
            success = true;
          } catch (e2) {
            print('Weather fallback error: $e2');
            if (mounted) {
              setState(() {
                _weatherTemp = "—";
                _weatherIcon = "⚠️";
                _weatherDesc = "Weather unavailable";
                _locationText = "—";
              });
            }
          }
        }
      }
    }
  }

  Future<void> _fetchAndParseWttr(String url) async {
    final response = await http.get(Uri.parse(url));

    if (response.statusCode != 200) {
      throw Exception("wttr.in returned ${response.statusCode}");
    }

    final data = jsonDecode(response.body);

    // Current condition
    final current = data['current_condition']?[0];
    if (current == null) throw Exception("No current_condition");

    final tempC = current['temp_C'] ?? "—";
    final weatherCode = current['weatherCode'] ?? "999"; // fallback
    final windKph = current['windspeedKmph'] ?? "—";
    final city = data['nearest_area']?[0]?['areaName']?[0]?['value'] ?? "—";

    // Map weather code → icon + description
    // (wttr.in uses World Meteorological Organization-ish codes)
    String icon = "🌫️";
    String desc = "Unknown";

    final code = int.tryParse(weatherCode) ?? 999;

    if (code <= 119) {
      icon = "☀️";
      desc = "Sunny/Clear";
    } else if (code <= 260) {
      icon = "⛅";
      desc = "Cloudy";
    } else if (code <= 299) {
      icon = "🌤️";
      desc = "Partly cloudy";
    } else if (code <= 399) {
      icon = "🌧️";
      desc = "Rain";
    } else if (code <= 499) {
      icon = "🌦️";
      desc = "Showers";
    } else if (code <= 599) {
      icon = "❄️";
      desc = "Snow";
    } else if (code <= 699) {
      icon = "🌫️";
      desc = "Fog/Mist";
    } else if (code <= 799) {
      icon = "⛈️";
      desc = "Thunderstorm";
    } else {
      icon = "🌪️";
      desc = "Extreme";
    }

    setState(() {
      _weatherTemp = tempC;
      _weatherIcon = icon;
      _weatherDesc = "$desc • ${windKph}km/h";
      _locationText = city;
    });
  }

  void _updateGlobalDialogue(String text, {String? english, String? emotion}) {
    _dialogueFadeTimer?.cancel();
    setState(() {
      _globalDialogueJp = text;
      _globalDialogueEn = english;
      _isGlobalSpeaking = true;
    });

    _dialogueFadeTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _isGlobalSpeaking = false);
      }
    });

    // Also forward to VRM
    _postMessageToVrm(text, english: english, emotion: emotion);
  }

  String _getJsValue(String path) {
    try {
      final obj = WebUtils.getPropertyByPath(path);
      return obj?.toString() ?? 'Unknown';
    } catch (_) {
      return 'Unavailable';
    }
  }

  int _getJsInt(String path) {
    final val = _getJsValue(path);
    return int.tryParse(val) ?? 0;
  }

  void _updateTime() {
    final DateTime now = DateTime.now();
    setState(() {
      _currentTime =
          "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";
    });
  }

  void openAiChat() {
    // Check if model is already loaded or 'none' (offline mode)
    final isModelReady = LlmService.isReady;
    final isOffline = ModelConfig.activeModelId == 'none';

    if (isModelReady || isOffline) {
      // Model already downloaded on Loader Gate or offline — open chat directly
      setState(() {
        _llmLoading = false;
        _llmProgress = 100;
      });
    } else {
      // Model not yet loaded — show download progress
      setState(() {
        _llmLoading = true;
        _llmProgress = 0;
      });

      LlmService.init((p) {
        setState(() {
          _llmProgress = p;
        });
        if (p >= 100) {
          setState(() {
            _llmLoading = false;
          });
        }
      });
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 1000,
            height: 500,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              border: Border.all(color: Colors.grey.shade700),
            ),
            child: Stack(
              children: [
                if (_llmLoading)
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(value: _llmProgress / 100),
                        SizedBox(height: 20),
                        Text("Loading AI... $_llmProgress%",
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  )
                else if (kIsWeb)
                  Row(
                    children: [
                      const SizedBox(
                        width: 300,
                        height: 500,
                        child: VrmMaidView(showVoiceControls: false),
                      ),
                      Expanded(
                        child: AiChatPanel(
                          chatHistory: chatHistory,
                          onCommand: (cmd) {
                            Navigator.of(context).pop();
                            _processCommand(cmd);
                          },
                        ),
                      ),
                    ],
                  )
                else
                  AiChatPanel(
                    chatHistory: chatHistory,
                    onCommand: (cmd) {
                      Navigator.of(context).pop();
                      _processCommand(cmd);
                    },
                  ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(context).pop();
                    },
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(4),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) {
      if (mounted) {
        setState(() => _isAiChatOpen = false);
      }
    });

    setState(() => _isAiChatOpen = true);
  }

  Future<void> _launchEmail() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'anggagant@gmail.com',
      query: encodeQueryParameters(<String, String>{
        'subject': '[COLLABORATION] Project Inquiry',
        'body':
            'Hello Windstrom5,\n\nI saw your portfolio and would like to discuss a potential project...'
      }),
    );
    if (!await launchUrl(emailLaunchUri,
        mode: LaunchMode.externalApplication)) {
      throw 'Could not launch $emailLaunchUri';
    }
  }

  String? encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  Future<void> _processCommand(String rawCommand) async {
    final command = rawCommand.trim();
    setState(() {
      additionalTerminalOutput.add("windstrom5@portfolio:~\$ $command");
    });

    final cmd = command.toLowerCase();

    if (cmd == "help") {
      _showHelp();
    } else if (cmd == "ls") {
      additionalTerminalOutput.add(
          "projects  certificates  education  profile  resume.pdf  portfolio.pdf  tic_tac_toe  rock_paper_scissors  poker  chess  faraway  minesweeper  image_lab");
    } else if (cmd.startsWith("open ")) {
      String target = cmd.substring(5).trim();
      int? index;
      if (target == "projects") {
        index = 1;
      } else if (target == "certificates")
        index = 2;
      else if (target == "education")
        index = 3;
      else if (target == "profile")
        index = 4;
      else if (target == "experience")
        index = 5;
      else if (target == "tic_tac_toe" || target == "tictactoe")
        index = 6;
      else if (target == "rock_paper_scissors" || target == "rps")
        index = 7;
      else if (target == "poker")
        index = 8;
      else if (target == "chess")
        index = 9;
      else if (target == "faraway")
        index = 11;
      else if (target == "minesweeper" || target == "mines")
        index = 12;
      else if (target == "image" || target == "image_lab")
        index = 10;
      else if (target.startsWith("resume.pdf") || target.startsWith("cv.pdf")) {
        final bool isElegant =
            target.contains("--elegant") || target.contains("-e");
        final bool isPro = target.contains("--pro") || target.contains("-p");
        final bool isAts = target.contains("--ats") || target.contains("-a");

        String themeType = 'midnight';
        String themeName = 'Midnight Cyber (Dark)';
        String fileName = 'resume_angga.pdf';

        if (isAts) {
          themeType = 'ats';
          themeName = 'ATS-Friendly (Single Column B&W)';
          fileName = 'resume_angga_ats.pdf';
        } else if (isElegant) {
          themeType = 'elegant';
          themeName = 'Professional Elegance (Light)';
          fileName = 'resume_angga_elegant.pdf';
        } else if (isPro) {
          themeType = 'executive_zen';
          themeName = 'Executive Zen (Ultra-Premium)';
          fileName = 'resume_angga_pro.pdf';
        }

        final pdfBytes = await ResumePdf().generate(
          projects: allProjects,
          experiences: allWorkExperiences,
          education: allEducation,
          achievements: allAchievements,
          themeType: themeType,
        );
        ResumePdf.downloadPdfWeb(pdfBytes, fileName);
        additionalTerminalOutput.add("Generating $themeName resume...");
        additionalTerminalOutput.add("Downloading $fileName...");
        return;
      } else if (target.startsWith("portfolio.pdf")) {
        final pdfBytes = await PortfolioPdf().generate(
          projects: allProjects,
        );
        PortfolioPdf.downloadPdfWeb(pdfBytes, 'portfolio_angga.pdf');
        additionalTerminalOutput.add("Generating printable portfolio PDF...");
        additionalTerminalOutput.add("Downloading portfolio_angga.pdf...");
        return;
      }

      if (index != -1) {
        setState(() {
          _selectedIndex = index!;
        });
      } else {
        additionalTerminalOutput.add("Target not found: $target");
      }
    } else if (cmd == "clear") {
      setState(() => additionalTerminalOutput.clear());
    } else if (cmd == "close" || cmd == "exit") {
      setState(() => _selectedIndex = -1);
    }
    // ─── New commands ───────────────────────────────────────
    else if (cmd == "whoami") {
      additionalTerminalOutput.add("windstrom5");
    } else if (cmd == "pwd") {
      additionalTerminalOutput.add("/home/windstrom5/portfolio");
    } else if (cmd == "uname -a") {
      additionalTerminalOutput
          .add("Linux portfolio 6.8.0-flutter #1 SMP PREEMPT_DYNAMIC "
              "Flutter Web x86_64 GNU/Linux");
    } else if (cmd == "uptime") {
      final diff = DateTime.now().difference(_appStartTime);
      final d = diff.inDays;
      final h = diff.inHours % 24;
      final m = diff.inMinutes % 60;
      final s = diff.inSeconds % 60;
      additionalTerminalOutput
          .add(" ${d}d ${h}h ${m}m ${s}s  (since page opened)");
    } else if (cmd == "neofetch" || cmd == "sysinfo") {
      final diff = DateTime.now().difference(_appStartTime);
      final uptime =
          "${diff.inHours}h ${diff.inMinutes % 60}m ${diff.inSeconds % 60}s";

      final cores = _getJsInt('navigator.hardwareConcurrency');
      final ramGb = _getJsValue('navigator.deviceMemory');
      final w = _getJsInt('screen.width');
      final h = _getJsInt('screen.height');
      final dpr = double.tryParse(_getJsValue('devicePixelRatio')) ?? 1.0;

      additionalTerminalOutput.addAll([
        "  OS: Flutter Web / Browser Distro",
        "  Host: Windstrom5 Portfolio",
        "  Kernel: WebGPU / CanvasKit",
        "  Uptime: $uptime",
        "  Resolution: ${w}x$h @ ${dpr.toStringAsFixed(1)}x",
        if (cores > 0) "  CPU threads: $cores",
        if (ramGb != 'Unknown' && ramGb != '0')
          "  Memory: ~$ramGb GB (browser estimate)",
        "  Shell: Emulated zsh",
        "  Theme: Dracula",
        "  Browser: ${_getJsValue('navigator.userAgent').split(' ').lastWhere((e) => e.contains('/'), orElse: () => 'Unknown')}",
        "",
        "  Note: Limited to browser-exposed info (privacy restrictions)",
      ]);
    } else if (cmd == "browser-info" || cmd == "device-info") {
      final ua = _getJsValue('navigator.userAgent');
      final platform = _getJsValue('navigator.platform');
      final vendor = _getJsValue('navigator.vendor');
      final cores = _getJsInt('navigator.hardwareConcurrency');
      final mem = _getJsValue('navigator.deviceMemory');
      final lang = _getJsValue('navigator.language');
      final screen =
          "${_getJsInt('screen.width')}×${_getJsInt('screen.height')}";

      additionalTerminalOutput.addAll([
        "Browser/Device Info (real values from browser):",
        "───────────────────────────────────────────────",
        "User Agent     : $ua",
        "Platform       : $platform",
        "Vendor         : $vendor",
        if (cores > 0) "Logical CPU cores : $cores",
        if (mem != 'Unknown' && mem != '0') "Approx. RAM (GB)  : $mem",
        "Screen         : $screen px",
        "Language       : $lang",
        "Touch support  : ${_getJsInt('navigator.maxTouchPoints') > 0 ? 'Yes' : 'No'}",
        "",
      ]);
    } else if (cmd == "fortune") {
      const fortunes = [
        "The best way to predict the future is to implement it.",
        "コードが動いた瞬間が一番気持ちいいよね～",
        "There are 10 types of people: those who understand binary, and those who don't.",
        "先輩…もうちょっとだけ一緒にいよ？",
        "Debugging is twice as hard as writing the code in the first place.",
      ];
      final randomLine = fortunes[Random().nextInt(fortunes.length)];
      additionalTerminalOutput.add(randomLine);
    } else if (cmd == "df -h") {
      final w = _getJsInt('screen.width');
      final h = _getJsInt('screen.height');
      final totalPx = (w * h / 1e6).toStringAsFixed(1); // mega-pixels as "GB"
      additionalTerminalOutput.addAll([
        "Filesystem      Size  Used Avail Use% Mounted on",
        "/dev/screen    ${totalPx}G  4.2G  ${(double.parse(totalPx) * 0.6).toStringAsFixed(1)}G  42% /",
        "tmpfs           512M     0  512M   0% /dev/shm",
        "(browser doesn't expose real disk — using screen resolution as metaphor)",
      ]);
    } else if (cmd == "free -h") {
      final ramStr = _getJsValue('navigator.deviceMemory');

      // Safely parse the approximate RAM in GB
      final totalGb =
          double.tryParse(ramStr) ?? 8.0; // fallback to 8 if unavailable

      // Make reasonable estimates (browser only gives rough value)
      final usedGb = totalGb * 0.45; // pretend ~45% used
      final freeGb = totalGb * 0.55;
      final buffCache = totalGb * 0.15; // pretend some cached

      final totalStr = '${totalGb.toStringAsFixed(1)}G';
      final usedStr = '${usedGb.toStringAsFixed(1)}G';
      final freeStr = '${freeGb.toStringAsFixed(1)}G';
      final availStr = '${(freeGb + buffCache).toStringAsFixed(1)}G';

      additionalTerminalOutput.addAll([
        "              total        used        free      shared  buff/cache   available",
        "Mem:           $totalStr       $usedStr       $freeStr         0B       ${buffCache.toStringAsFixed(1)}G        $availStr",
        "Swap:          2.0G          0B       2.0G",
        "(browser only exposes approximate total RAM — values are estimates)",
      ]);
    } else if (cmd == "lsb_release -a") {
      final ua = _getJsValue('navigator.userAgent').toLowerCase();
      String distro = "Unknown";
      if (ua.contains("windows")) {
        distro = "Windows-like";
      } else if (ua.contains("mac"))
        distro = "macOS-like";
      else if (ua.contains("linux"))
        distro = "Linux-like";
      else if (ua.contains("android"))
        distro = "Android-like";
      else if (ua.contains("iphone") || ua.contains("ipad"))
        distro = "iOS-like";

      additionalTerminalOutput.addAll([
        "No LSB modules are available.",
        "Distributor ID: FlutterWeb",
        "Description:    Custom Flutter Linux Distro ($distro)",
        "Release:        25.10 (Oracular Oriole vibe)",
        "Codename:       portfolio",
      ]);
    } else if (cmd == "cat /proc/cpuinfo") {
      final cores = _getJsInt('navigator.hardwareConcurrency');
      additionalTerminalOutput.addAll([
        "processor       : 0",
        "model name      : Browser Emulated CPU",
        "cpu MHz         : Variable (browser throttled)",
        "cache size      : Unknown",
        "physical id     : 0",
        "siblings        : $cores",
        "core id         : 0",
        "cpu cores       : $cores",
        "... (only logical cores are visible from browser)",
      ]);
    } else if (cmd == "cat /etc/os-release") {
      additionalTerminalOutput.addAll([
        'PRETTY_NAME="Flutter Portfolio OS"',
        'NAME="FlutterWeb"',
        'ID=flutterweb',
        'ID_LIKE=linux',
        'VERSION_ID="2025"',
        'HOME_URL="https://github.com/Windstrom5"',
        'SUPPORT_URL="https://x.com/Windstrom57"',
        'BUG_REPORT_URL="https://github.com/Windstrom5/project_test/issues"',
      ]);
    } else if (cmd == "echo \$LANG") {
      final lang = _getJsValue('navigator.language') ??
          _getJsValue('navigator.languages[0]') ??
          'en-US';
      additionalTerminalOutput.add(lang);
    } else if (cmd == "env") {
      final lang = _getJsValue('navigator.language') ?? 'en-US';
      additionalTerminalOutput.addAll([
        "TERM=portfolio-terminal",
        "LANG=$lang",
        "SHELL=emulated-zsh",
        "USER=windstrom5",
        "HOME=/home/windstrom5",
        "PATH=/usr/local/bin:/usr/bin:/bin",
        "DISPLAY=:0 (web)",
        "TZ=Asia/Jakarta", // you can change if needed
      ]);
    } else if (cmd == "hostname") {
      additionalTerminalOutput.add("portfolio");
    } else if (cmd == "ps") {
      additionalTerminalOutput.addAll([
        "  PID TTY          TIME CMD",
        "    1 ?        00:00:02 flutter_engine",
        "  420 tty1     00:00:00 zsh (emulated)",
        "  666 ?        00:00:01 vrm_maid_process",
        " 1337 pts/0    00:00:00 tic_tac_toe",
        " 4242 pts/0    00:00:00 rock_paper_scissors",
        "(only fun fake processes — real ones hidden)",
      ]);
    } else if (cmd.startsWith("zutomayo") ||
        cmd.startsWith("ztmy") ||
        cmd.startsWith("jpop") ||
        cmd.startsWith("playlist")) {
      final parts = cmd.split(" ");
      final target = parts.length > 1 ? parts[1].toLowerCase() : "";

      if (target == "zutomayo" || target == "ztmy") {
        additionalTerminalOutput.addAll([
          "",
          "  ✦ ずっと真夜中でいいのに。 (ZUTOMAYO)",
          "  ► Frontperson: ACA-Ne (ACAね)",
          "  ► Secret Weapon: Open Toaster & CRT TVs",
          "  ► Vibe: Slap bass, upbeat pop melodies masking melancholic lyrics.",
          "  ► Breakthrough: \"Byoushin wo Kamu\" (2018)",
          "  [||||||||||||||||||] 100% Midnight Energy 🌙",
          "",
        ]);
      } else if (target == "yoasobi") {
        additionalTerminalOutput.addAll([
          "",
          "  ✦ YOASOBI",
          "  ► Members: Ayase (Producer) & ikura (Vocals)",
          "  ► Concept: \"Turning novels into music\"",
          "  ► Vibe: High-bpm electropop with deceptively dark undertones.",
          "  ► Breakthrough: \"Yoru ni Kakeru\" (2019)",
          "  [||||||||||||||||||] 100% Novel-to-Pop 📖",
          "",
        ]);
      } else if (target == "ado") {
        additionalTerminalOutput.addAll([
          "",
          "  ✦ Ado (アド)",
          "  ► Status: Utaite Icon / Uta Vocalist",
          "  ► Voice Range: Absolute. Growls to angelic highs.",
          "  ► Vibe: Rebellious, raw emotion, unmatched vocal dexterity.",
          "  ► Breakthrough: \"Usseewa\" (2020) at age 17",
          "  [||||||||||||||||||] 100% Rebellious Energy 💥",
          "",
        ]);
      } else if (target == "yorushika") {
        additionalTerminalOutput.addAll([
          "",
          "  ✦ ヨルシカ (Yorushika)",
          "  ► Members: n-buna (Producer) & suis (Vocals)",
          "  ► Motif: Summer nostalgia, literature, and farewells.",
          "  ► Vibe: Acoustic-rock blending into emotional, poetic masterpieces.",
          "  ► Breakthrough: \"Dakara Boku wa Ongaku wo Yameta\" (2019)",
          "  [||||||||||||||||||] 100% Summer Melancholy 🌻",
          "",
        ]);
      } else if (target == "yurrycanon" ||
          target == "yurry" ||
          target == "tsukuyomi") {
        additionalTerminalOutput.addAll([
          "",
          "  ✦ ユーリィ・カノン (Yurry Canon / Tsukuyomi)",
          "  ► Status: Vocaloid Producer / Band Founder",
          "  ► Signature: High-speed piano, complex rhythms, theatrical rock.",
          "  ► Vibe: Frenetic energy mixed with deep mythological storytelling.",
          "  ► Breakthrough: \"Dareka no Shinzou wo Tsukutta Koto ga Aru ka\" (2018)",
          "  [||||||||||||||||||] 100% Theatrical Rock 🎭",
          "",
        ]);
      } else {
        // Main List
        additionalTerminalOutput.addAll([
          "",
          "  ♪ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━",
          "  ♪  MIDNIGHT J-POP RADIO  🌙  // windstrom5.fm",
          "  ♪ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━",
          "  (Type 'jpop [name]' for detailed artist files!)",
          "",
          "  ♪ ずっと真夜中でいいのに。 (ZUTOMAYO)",
          "    ∟ 勘冴えて悔しいわ // 暗く黒く // 秒針を噛む",
          "",
          "  ♪ YOASOBI",
          "    ∟ 夜に駆ける // アイドル // 怪物",
          "",
          "  ♪ Ado",
          "    ∟ うっせぇわ // 踊 // 唱",
          "",
          "  ♪ ヨルシカ (Yorushika)",
          "    ∟ だから僕は音楽を辞めた // ただ君に晴れ",
          "",
          "  ♪ ユーリィ・カノン (Yurry Canon / Tsukuyomi)",
          "    ∟ だれかの心臓になれたなら // 月詠み",
          "",
          "  ♪ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━",
          "  🌙 Now entering: midnight mode",
          "  ✦ \"The night is young and the music never stops...\"",
          "",
        ]);
      }
    } else {
      additionalTerminalOutput.add("Command not found: $cmd    (try 'help')");
    }

    // Optional: auto-scroll would require ScrollController on the SingleChildScrollView
    _scrollToBottom();
  }

  void _showHelp() {
    setState(() {
      additionalTerminalOutput.addAll([
        "Available commands:",
        "  ls                     list sections & files",
        "  open <name>            open section/file (projects, tic_tac_toe, faraway, minesweeper…)",
        "                         (Use 'open resume.pdf --elegant' for Professional Elegance)",
        "                         (Use 'open resume.pdf --pro' for Executive Zen Ultra-Premium)",
        "                         (Use 'open resume.pdf --ats' for ATS-Friendly Layout)",
        "                         (Use 'open portfolio.pdf' for Printable Project Portfolio)",
        "  ──────────────────────────────────────────────",
        "  whoami                 show current user",
        "  pwd                    print working directory",
        "  uname -a               show system/kernel info",
        "  uptime                 show time since page load",
        "  neofetch / sysinfo     beautiful system overview",
        "  browser-info           browser & device details",
        "  df -h                 disk usage (browser-style)",
        "  free -h                memory usage (approximate)",
        "  lsb_release -a         distribution info",
        "  cat /proc/cpuinfo      cpu information (limited)",
        "  cat /etc/os-release    os release details",
        "  echo \$LANG            current language",
        "  env                    environment variables",
        "  hostname               show hostname",
        "  ps                     process list (fun version)",
        "  fortune                random quote",
        "  clear                  clear terminal",
        "  help                   this help",
        "  close / exit           close window",
        "",
      ]);
    });
  }

  // ==========================================
  // 🖥️ LINUX WINDOW FRAME WIDGET
  // ==========================================
  Widget _buildWindowFrame({
    required Widget child,
    required String title,
    required int windowId,
    required Function(Offset) onDrag,
    bool isMaximized = false,
    bool canResize = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E), // Terminal/Window Dark BG
        borderRadius: BorderRadius.circular(isMaximized ? 6 : 8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
        border: Border.all(color: const Color(0xFF44475a), width: 1),
      ),
      child: Column(
        children: [
          // --- Title Bar ---
          GestureDetector(
            onPanUpdate: (details) => onDrag(details.delta),
            onDoubleTap: canResize ? () => _toggleMaximize(windowId) : null,
            child: MouseRegion(
              cursor: isMaximized
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.move,
              child: Container(
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFF282a36),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                  border: Border(bottom: BorderSide(color: Color(0xFF44475a))),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    // Traffic lights: every one of them does something.
                    _WindowControl(
                      color: const Color(0xFFFF5555),
                      icon: Icons.close,
                      tooltip: "Close",
                      onTap: () => _removeWindow(windowId),
                    ),
                    _WindowControl(
                      color: const Color(0xFFF1FA8C),
                      icon: Icons.remove,
                      tooltip: "Minimize (reopen from the dock)",
                      onTap: () => _minimizeWindow(windowId),
                    ),
                    if (canResize)
                      _WindowControl(
                        color: const Color(0xFF50FA7B),
                        icon: isMaximized
                            ? Icons.close_fullscreen
                            : Icons.open_in_full,
                        tooltip: isMaximized ? "Restore" : "Maximize",
                        onTap: () => _toggleMaximize(windowId),
                      ),
                    Expanded(
                      child: Center(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFCFD3DC),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    // Balances the controls so the title stays centred.
                    SizedBox(width: canResize ? 96 : 64),
                  ],
                ),
              ),
            ),
          ),
          // --- Content ---
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(8),
                bottomRight: Radius.circular(8),
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 💻 TERMINAL CONTENT (HOME)
  // ==========================================
  Widget _buildTerminalHome() {
    // Green terminal text style
    final termStyle =
        TextStyle(color: const Color(0xFF50FA7B), fontSize: 16.sp);
    final whiteStyle = TextStyle(color: Colors.white, fontSize: 16.sp);

    return SingleChildScrollView(
      controller: _terminalScrollController,
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText.rich(
            TextSpan(
              children: [
                TextSpan(text: "windstrom5@portfolio", style: termStyle),
                TextSpan(text: ":", style: whiteStyle),
                TextSpan(
                    text: "~\$ ",
                    style:
                        TextStyle(color: Colors.blueAccent, fontSize: 16.sp)),
                TextSpan(text: "./neofetch\n", style: whiteStyle),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Image instead of ASCII Art
              if (MediaQuery.of(context).size.width > 600)
                CircleAvatar(
                  radius: 100.r,
                  backgroundImage: AssetImage('assets/profile.jpg'),
                ),
              SizedBox(width: 20.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("OS: Custom Flutter Distro x86_64", style: whiteStyle),
                    Text("Host: Windstrom5 Portfolio", style: whiteStyle),
                    Text("Kernel: 5.15.0-generic", style: whiteStyle),
                    Text("Uptime: Forever", style: whiteStyle),
                    Text("Packages: 5 (Education, Projects...)",
                        style: whiteStyle),
                    Text("Shell: ZSH 5.8", style: whiteStyle),
                    Text("Theme: Dracula Dark", style: whiteStyle),
                    SizedBox(height: 15.h),
                    Text("--- BIO ---",
                        style: TextStyle(
                            color: Colors.purpleAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 18.sp)),
                    SizedBox(height: 5.h),
                    Text(
                      "Hello, I'm Angga Nugraha.\nTech Engineer at Kyou Hobby Shop, based in Yogyakarta.\nFull stack, backend focused, always learning.",
                      style: whiteStyle.copyWith(height: 1.5),
                    ),
                    SizedBox(height: 15.h),
                    Text("--- SKILLS ---",
                        style: TextStyle(
                            color: Colors.purpleAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 18.sp)),
                    SizedBox(height: 5.h),
                    Wrap(
                      spacing: 10,
                      children: [
                        _termSkill("Kotlin", Colors.purple),
                        _termSkill("Go", Colors.cyan),
                        _termSkill("Swift", Colors.deepOrange),
                        _termSkill("Laravel", Colors.red),
                        _termSkill("Flutter", Colors.lightBlue),
                        _termSkill("Vue.js", Colors.green),
                      ],
                    ),
                    SizedBox(height: 15.h),
                    _buildCvActions(),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20.h),
          ...additionalTerminalOutput
              .map((line) => Text(line, style: whiteStyle)),
          SizedBox(height: 10.h),
          Row(
            children: [
              Text("windstrom5@portfolio:~\$ ", style: termStyle),
              Expanded(
                child: TextField(
                  controller: _terminalController,
                  style: whiteStyle,
                  autofocus: true,
                  onSubmitted: (value) {
                    _processCommand(value);
                    _terminalController.clear();
                  },
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '',
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                  cursorColor: const Color(0xFF50FA7B),
                  cursorWidth: 10.0,
                  cursorRadius: Radius.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isGeneratingPdf = false;

  Future<void> _downloadResume(String themeType, String fileName) async {
    if (_isGeneratingPdf) return;
    setState(() => _isGeneratingPdf = true);
    try {
      final pdfBytes = themeType == 'portfolio'
          ? await PortfolioPdf().generate(projects: allProjects)
          : await ResumePdf().generate(
              projects: allProjects,
              experiences: allWorkExperiences,
              education: allEducation,
              achievements: allAchievements,
              themeType: themeType,
            );
      if (themeType == 'portfolio') {
        PortfolioPdf.downloadPdfWeb(pdfBytes, fileName);
      } else {
        ResumePdf.downloadPdfWeb(pdfBytes, fileName);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Downloaded $fileName")),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Couldn't create the PDF. Please try again.")),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  /// One clear primary action (download CV), the other formats grouped in a
  /// menu, and quick links to experience and contact.
  Widget _buildCvActions() {
    const formats = [
      ('elegant', 'resume_angga_elegant.pdf', 'CV, elegant layout',
          Icons.business_center),
      ('executive_zen', 'resume_angga_pro.pdf', 'CV, professional layout',
          Icons.stars),
      ('ats', 'resume_angga_ats.pdf', 'CV, ATS-friendly (plain text)',
          Icons.description),
      ('portfolio', 'portfolio_angga.pdf', 'Project portfolio',
          Icons.work),
    ];
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
    const pad = EdgeInsets.symmetric(horizontal: 16, vertical: 14);
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ElevatedButton.icon(
          onPressed: _isGeneratingPdf
              ? null
              : () => _downloadResume('midnight', 'resume_angga.pdf'),
          icon: _isGeneratingPdf
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.download, size: 18),
          label: Text(_isGeneratingPdf ? "Preparing PDF..." : "Download CV"),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2E7D32),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFF2E7D32).withOpacity(0.6),
            disabledForegroundColor: Colors.white70,
            padding: pad,
            shape: shape,
            textStyle: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        PopupMenuButton<int>(
          tooltip: "Other CV formats",
          enabled: !_isGeneratingPdf,
          color: const Color(0xFF282a36),
          onSelected: (i) => _downloadResume(formats[i].$1, formats[i].$2),
          itemBuilder: (_) => [
            for (var i = 0; i < formats.length; i++)
              PopupMenuItem<int>(
                value: i,
                child: Row(
                  children: [
                    Icon(formats[i].$4, size: 18, color: Colors.white70),
                    const SizedBox(width: 10),
                    Text(formats[i].$3,
                        style: const TextStyle(color: Colors.white)),
                  ],
                ),
              ),
          ],
          child: Container(
            padding: pad,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white38),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Other formats",
                    style: TextStyle(color: Colors.white, fontSize: 15)),
                SizedBox(width: 6),
                Icon(Icons.expand_more, color: Colors.white, size: 18),
              ],
            ),
          ),
        ),
        TextButton.icon(
          onPressed: () => _addWindow(5),
          icon: const Icon(Icons.work_outline, size: 18),
          label: const Text("Work experience"),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF8BE9FD),
            padding: pad,
            textStyle: const TextStyle(fontSize: 15),
          ),
        ),
        TextButton.icon(
          onPressed: _launchEmail,
          icon: const Icon(Icons.mail_outline, size: 18),
          label: const Text("Email me"),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF8BE9FD),
            padding: pad,
            textStyle: const TextStyle(fontSize: 15),
          ),
        ),
      ],
    );
  }

  Widget _termSkill(String name, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(name, style: TextStyle(color: color, fontSize: 12.sp)),
    );
  }

  void _addWindow(int index) {
    if (index == -1) return;
    
    // Check if window already exists
    final existing = _openWindows.indexWhere((w) => w.id == index);
    if (existing != -1) {
      // Bring to front
      setState(() {
        final win = _openWindows.removeAt(existing);
        win.isMinimized = false;
        _openWindows.add(win);
        _selectedIndex = index;
      });
      return;
    }

    // --- Session Tracking ---
    // If it's a game (index >= 6), track start time
    if (index >= 6) {
      _startTimes[index] = DateTime.now();
    }

    // Create new window
    final title = _getTitle(index);

    // Default cascading position
    double left = 400.0 + (_openWindows.length * 40).w;
    double top = 150.0 + (_openWindows.length * 40).h;

    // Optimization for Game Lab / Desktop Dashboard (more centered)
    if (index == -2) {
      left = 250.w;
      top = 100.h;
    }

    final Size screen = MediaQuery.of(context).size;
    final win = WindowInstance(
      id: index,
      title: title,
      position: _clampWindowPosition(Offset(left, top), screen),
    );

    setState(() {
      _openWindows.add(win);
      _selectedIndex = index;
    });
  }

  /// Size of a floating (not maximized) window, never larger than the screen.
  Size _windowSize(Size screen) {
    return Size(
      min(1000.w, screen.width - 24).clamp(280.0, 4000.0).toDouble(),
      min(650.h, screen.height - _windowTopInset - 24)
          .clamp(240.0, 4000.0)
          .toDouble(),
    );
  }

  /// Space reserved at the top for the dock / status bar.
  double get _windowTopInset => max(100.h, 64.0);

  /// Keeps at least the title bar on screen so a window can always be grabbed.
  Offset _clampWindowPosition(Offset pos, Size screen) {
    final Size size = _windowSize(screen);
    final double maxLeft = max(12.0, screen.width - size.width - 12);
    final double maxTop = max(_windowTopInset, screen.height - 48);
    return Offset(
      pos.dx.clamp(12.0, maxLeft).toDouble(),
      pos.dy.clamp(_windowTopInset, maxTop).toDouble(),
    );
  }

  void _toggleMaximize(int index) {
    final i = _openWindows.indexWhere((w) => w.id == index);
    if (i == -1) return;
    setState(() => _openWindows[i].isMaximized = !_openWindows[i].isMaximized);
  }

  void _minimizeWindow(int index) {
    final i = _openWindows.indexWhere((w) => w.id == index);
    if (i == -1) return;
    setState(() {
      _openWindows[i].isMinimized = true;
      final visible = _openWindows.where((w) => !w.isMinimized);
      _selectedIndex = visible.isNotEmpty ? visible.last.id : -1;
    });
  }

  void _removeWindow(int index) {
    // --- Session Calculation ---
    if (_startTimes.containsKey(index)) {
      final start = _startTimes.remove(index);
      final duration = DateTime.now().difference(start!).inSeconds;
      _playTimeSeconds[index] = (_playTimeSeconds[index] ?? 0) + duration;
      _savePlayTime();
    }

    setState(() {
      _openWindows.removeWhere((w) => w.id == index);
      if (_openWindows.isNotEmpty) {
        _selectedIndex = _openWindows.last.id;
      } else {
        _selectedIndex = -1;
      }
    });
  }

  Widget _getContentForIndex(int index) {
    switch (index) {
      case -2: // Game Lab
        return ProjectLibraryWidget(
          currentActiveIndex: _selectedIndex,
          runningGameIds: _openWindows.map((w) => w.id).toList(), 
          onLaunchProject: _addWindow,
          onStopProject: _removeWindow,
          playTimeSeconds: _playTimeSeconds,
          onClose: () => _removeWindow(-2),
        );
      case 0:
        return _buildTerminalHome();
      case 1:
        return const ProjectStoreApp();
      case 2:
        return _buildCertificatesView();
      case 3:
        return _buildEducationView();
      case 4:
        return _buildProfileView();
      case 5:
        return _buildExperienceView();
      case 6: // Tic Tac Toe
        return _buildTicTacToeView();
      case 7: // Rock Paper Scissors
        return _buildRpsView();
      case 8: // Poker
        return _buildPokerView();
      case 9: // Chess
        return _buildChessView();
      case 10: // Image Lab
        return const ImageProcessor();
      case 11: // Faraway
        return const FarawayGame();
      case 12: // Minesweeper
        return const MinesweeperApp();
      case 13: // Soccer Dashboard
        return _buildSoccerView();
      case 14: // Gaming Showcase
        return _buildShowcaseView();
      case 15: // Eldritch SQL
        return EldritchQueryGame(
          onClose: () => _removeWindow(15),
        );
      case 16: // DOOM (1993)
        return DoomGame(onSpeak: _updateGlobalDialogue);
      case 17: // Neon Racer
        return NeonRacerGame(onSpeak: _updateGlobalDialogue);
      case 18: // Void RPG
        return VoidRpgGame(onSpeak: _updateGlobalDialogue);
      case 19: // Hacker Tycoon
        return HackerTycoonGame(onSpeak: _updateGlobalDialogue);
      default:
        return Container();
    }
  }

  // ==========================================
  // 📂 CONTENT SWITCHER
  // ==========================================
  Widget _buildBodyContent() {
    if (_openWindows.isEmpty) {
      return const SizedBox();
    }

    final Size screen = MediaQuery.of(context).size;
    // Small screens can't fit floating windows: show them full screen.
    final bool forceFull = screen.width < 800;

    return Stack(
      children: _openWindows.where((w) => !w.isMinimized).map((win) {
        final bool full = forceFull || win.isMaximized;
        final Size size = _windowSize(screen);
        final Offset pos = _clampWindowPosition(win.position, screen);
        return Positioned(
          key: ValueKey("win_${win.id}"),
          left: full ? 8 : pos.dx,
          top: full ? _windowTopInset : pos.dy,
          width: full ? screen.width - 16 : size.width,
          height: full ? screen.height - _windowTopInset - 8 : size.height,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent, // Allow taps to pass through to content
            onTap: () {
              if (_openWindows.last.id != win.id) {
                setState(() {
                  _openWindows.removeWhere((w) => w.id == win.id);
                  _openWindows.add(win);
                  _selectedIndex = win.id;
                });
              }
            },
            child: _buildWindowFrame(
              title: win.title,
              child: _getContentForIndex(win.id),
              windowId: win.id,
              isMaximized: full,
              canResize: !forceFull,
              onDrag: (details) {
                if (full) return;
                setState(() {
                  win.position =
                      _clampWindowPosition(win.position + details, screen);

                  // --- Reactive Blocking Logic (Synced to Title Bar Drag) ---
                  final bool wasBlocked = _isVrmBlocked;
                  final double screenHeight = MediaQuery.of(context).size.height;
                  final Rect sakuraZone =
                      Rect.fromLTWH(20.w, screenHeight - 425.h, 305.w, 405.h);

                  bool currentlyBlocked = false;
                  for (var w in _openWindows) {
                    final Rect wRect =
                        Rect.fromLTWH(w.position.dx, w.position.dy, 1000.w, 650.h);
                    if (wRect.overlaps(sakuraZone)) {
                      currentlyBlocked = true;
                      break;
                    }
                  }

                  _isVrmBlocked = currentlyBlocked;
                  if (wasBlocked != _isVrmBlocked) {
                    _vrmController.setEmotion(_isVrmBlocked ? 'fun' : 'joy');
                    if (_isVrmBlocked) {
                      _vrmController.wave();
                    }
                  }

                  // Speech Logic inside onDrag
                  if (_isVrmBlocked) {
                    final now = DateTime.now();
                    if (_lastBlockingSpeechTime == null ||
                        now.difference(_lastBlockingSpeechTime!) >
                            const Duration(seconds: 20)) {
                      _lastBlockingSpeechTime = now;
                      final lines = [
                        "Master, you're blocking Sakura! I'm back here! ♪",
                        "Wait! I can't see anything with this window here... ♡",
                        "Excuse me, Visitor? You're hiding me! ~",
                        "Is this a game of hide and seek? ♪",
                      ];
                      final linesJp = [
                        "ちょっと！Sakuraが見えなくなっちゃうよ～！♪",
                        "待って！画面が見えないよ、お客様！♡",
                        "あ、お客様？前の方がいいな～！～",
                        "これって、かくれんぼかな？♪",
                      ];
                      final r = Random().nextInt(lines.length);
                      _vrmController.speak(linesJp[r],
                          english: lines[r], emotion: 'fun');
                    }
                  }

                  // Focus window on drag
                  if (_openWindows.last.id != win.id) {
                    _openWindows.removeWhere((w) => w.id == win.id);
                    _openWindows.add(win);
                  }
                });
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCertificatesView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(32.r),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Header
          _buildPageHeader(
            title: "PROFESSIONAL CERTIFICATIONS",
            subtitle: "Certificates and credentials earned",
            icon: Icons.verified,
            color: Colors.purpleAccent,
          ),
          SizedBox(height: 40.h),

          // Grid of Certificates
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 24.w,
              mainAxisSpacing: 24.h,
              childAspectRatio: 1.5,
            ),
            itemCount: allAchievements.length,
            itemBuilder: (context, index) {
              final ach = allAchievements[index];
              return _buildRetroCertificateCard(ach);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEducationView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(32.r),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Header
          _buildPageHeader(
            title: "ACADEMIC BACKGROUND",
            subtitle: "Foundations of knowledge and specialized study",
            icon: Icons.school,
            color: Colors.cyanAccent,
          ),
          SizedBox(height: 40.h),

          // Timeline/List of Education
          ...allEducation.map((edu) => _buildRetroEducationPage(edu)),
        ],
      ),
    );
  }

  Widget _buildPageHeader({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.only(bottom: 24.h),
      decoration: BoxDecoration(
        border:
            Border(bottom: BorderSide(color: color.withOpacity(0.3), width: 2)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Icon(icon, color: color, size: 32.sp),
          ),
          SizedBox(width: 24.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 24.sp,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                subtitle.toUpperCase(),
                style: GoogleFonts.vt323(
                  color: color.withOpacity(0.7),
                  fontSize: 16.sp,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRetroCertificateCard(AchievementModel ach) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.purpleAccent.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.purpleAccent.withOpacity(0.05),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    "assets/atma.jpg", // Fallback image as thumbnails might be missing
                    fit: BoxFit.cover,
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.8)
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 12.h,
                  left: 12.w,
                  child: Text(
                    ach.date,
                    style: GoogleFonts.vt323(
                        color: Colors.purpleAccent, fontSize: 14.sp),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ach.certificateName,
                  style: GoogleFonts.orbitron(
                    color: Colors.white,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 4.h),
                Text(
                  ach.organizationName,
                  style:
                      GoogleFonts.vt323(color: Colors.white70, fontSize: 14.sp),
                ),
                SizedBox(height: 12.h),
                // Key Learnings Header
                Text(
                  "VALIDATED SKILLS:",
                  style: GoogleFonts.orbitron(
                    color: Colors.purpleAccent.withOpacity(0.5),
                    fontSize: 10.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 4.h,
                  children: ach.skills
                      .map((s) => Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 6.w, vertical: 2.h),
                            decoration: BoxDecoration(
                              color: Colors.purpleAccent.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4.r),
                              border: Border.all(
                                  color: Colors.purpleAccent.withOpacity(0.3)),
                            ),
                            child: Text(
                              s.toUpperCase(),
                              style: GoogleFonts.vt323(
                                  color: Colors.purpleAccent, fontSize: 10.sp),
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRetroEducationPage(EducationModel edu) {
    // Dynamic asset path based on school name
    String assetPath = "assets/atma.jpg";
    if (edu.schoolName.contains("SMA")) assetPath = "assets/sman.jpg";
    if (edu.schoolName.contains("SMP")) assetPath = "assets/smpn.jpg";

    return Container(
      margin: EdgeInsets.only(bottom: 48.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Name & Meta (Left)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                      decoration: const BoxDecoration(
                        color: Colors.cyanAccent,
                      ),
                      child: Text(
                        edu.schoolName.toUpperCase(),
                        style: GoogleFonts.orbitron(
                          color: Colors.black,
                          fontSize: 24.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Icon(Icons.location_on,
                            color: Colors.cyanAccent, size: 16.sp),
                        SizedBox(width: 8.w),
                        Text(
                          edu.location,
                          style: GoogleFonts.vt323(
                              color: Colors.cyanAccent, fontSize: 18.sp),
                        ),
                        SizedBox(width: 24.w),
                        Icon(Icons.calendar_today,
                            color: Colors.white54, size: 14.sp),
                        SizedBox(width: 8.w),
                        Text(
                          edu.years,
                          style: GoogleFonts.vt323(
                              color: Colors.white70, fontSize: 18.sp),
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      edu.degreeType,
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.0,
                      ),
                    ),
                    Container(
                      margin: EdgeInsets.only(top: 4.h),
                      height: 2.h,
                      width: 100.w,
                      color: Colors.cyanAccent,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 32.w),
              // School Logo / Graphic (Right)
              Container(
                width: 140.r,
                height: 140.r,
                decoration: BoxDecoration(
                  color: Colors.black,
                  border: Border.all(color: Colors.cyanAccent, width: 3),
                  image: DecorationImage(
                    image: AssetImage(assetPath),
                    fit: BoxFit.cover,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyanAccent.withOpacity(0.3),
                      offset: const Offset(8, 8),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 40.h),

          // High-Energy Layout for Description & Learnings
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionSubheader("// DATA_DOMAIN"),
                    Container(
                      padding: EdgeInsets.all(16.r),
                      decoration: BoxDecoration(
                        border: Border(
                            left: BorderSide(color: Colors.white24, width: 1)),
                      ),
                      child: Text(
                        edu.description,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 16.sp,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 48.w),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionSubheader("// SKILL_INITIALIZATION"),
                    Container(
                      padding: EdgeInsets.all(20.r),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withOpacity(0.05),
                        border: Border.all(
                            color: Colors.cyanAccent.withOpacity(0.2)),
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(24.r),
                        ),
                      ),
                      child: Text(
                        edu.learnings,
                        style: GoogleFonts.jetBrainsMono(
                          color: Colors.cyanAccent,
                          fontSize: 14.sp,
                          height: 1.8,
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: edu.skills
                          .map((skill) => Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12.w, vertical: 6.h),
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  border: Border.all(
                                      color:
                                          Colors.cyanAccent.withOpacity(0.5)),
                                ),
                                child: Text(
                                  skill.toUpperCase(),
                                  style: GoogleFonts.vt323(
                                      color: Colors.white, fontSize: 13.sp),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 32.h),
          const Divider(color: Colors.white10),
        ],
      ),
    );
  }

  Widget _buildSectionSubheader(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Text(
        title,
        style: GoogleFonts.orbitron(
          color: Colors.white38,
          fontSize: 12.sp,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
    );
  }

  Widget _buildProfileView() {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Container(
          constraints: BoxConstraints(maxWidth: 520.w),
          padding: EdgeInsets.all(2.w), // Outer border padding
          decoration: BoxDecoration(
            color: Colors.cyanAccent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Container(
            padding: EdgeInsets.all(30.w),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1117), // Deep space black
              borderRadius: BorderRadius.circular(15.r),
              border: Border.all(color: Colors.cyanAccent.withOpacity(0.5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyanAccent.withOpacity(0.1),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // TOP HUD DECO
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("BIOS_ID: 8859-1",
                        style: GoogleFonts.vt323(
                            color: Colors.cyanAccent, fontSize: 10.sp)),
                    Row(
                      children: [
                        Container(
                            width: 20, height: 2, color: Colors.cyanAccent),
                        SizedBox(width: 5.w),
                        Container(
                            width: 4, height: 4, color: Colors.cyanAccent),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                // PROFILE IMAGE WITH SCANNERS
                Stack(
                  alignment: Alignment.center,
                  children: [
                    // Decorative rings
                    Container(
                      width: 140.w,
                      height: 140.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.cyanAccent.withOpacity(0.2),
                            width: 1),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withOpacity(0.3),
                            blurRadius: 25,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 60.r,
                        backgroundColor: Colors.cyan.withOpacity(0.1),
                        backgroundImage: const AssetImage('assets/profile.jpg'),
                      ),
                    ),
                    // Diagonal accents
                    Positioned(
                      top: 0,
                      right: 10,
                      child: Icon(Icons.qr_code_scanner,
                          color: Colors.cyanAccent, size: 20.sp),
                    ),
                  ],
                ),
                SizedBox(height: 25.h),
                // NAME & TITLE BLOCK
                Column(
                  children: [
                    Text(
                      "ANGGA NUGRAHA",
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    SizedBox(height: 5.h),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.cyanAccent),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(10.r),
                          bottomRight: Radius.circular(10.r),
                        ),
                      ),
                      child: Text(
                        "TECH ENGINEER @ KYOU HOBBY SHOP",
                        style: GoogleFonts.vt323(
                          color: Colors.cyanAccent,
                          fontSize: 12.sp,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20.h),

                // === ANIMATED STATS ROW ===
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _animatedStatCounter("5+", "PROJECTS", Colors.cyanAccent),
                    _animatedStatCounter(
                        "2+", "YEARS", const Color(0xFF50FA7B)),
                    _animatedStatCounter(
                        "10+", "TECH", const Color(0xFFFF79C6)),
                  ],
                ),
                SizedBox(height: 20.h),

                // === SOCIAL LINKS ROW ===
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _socialLink(FontAwesomeIcons.github, "GitHub",
                        "https://github.com/Windstrom5"),
                    SizedBox(width: 16.w),
                    _socialLink(FontAwesomeIcons.linkedin, "LinkedIn",
                        "https://linkedin.com/in/angganugraha"),
                    SizedBox(width: 16.w),
                    _socialLink(FontAwesomeIcons.xTwitter, "X / Twitter",
                        "https://x.com/Windstrom57"),
                  ],
                ),
                SizedBox(height: 25.h),

                // === ABOUT ME ===
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border(
                      left: BorderSide(
                          color: const Color(0xFFFF79C6), width: 3.w),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person,
                              color: const Color(0xFFFF79C6), size: 14.sp),
                          SizedBox(width: 6.w),
                          Text("ABOUT_ME",
                              style: GoogleFonts.orbitron(
                                  color: Colors.white,
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        "A passionate developer who thrives at the intersection of creativity and code. I love building engaging apps with smooth UX, exploring AI integration, and late-night coding sessions fueled by J-Pop. When I'm not writing code, I'm probably playing chess or watching anime.",
                        style: GoogleFonts.jetBrainsMono(
                          color: Colors.blueGrey.shade300,
                          fontSize: 11.sp,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20.h),

                // BIO DATA SECTION
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.03),
                    border: Border(
                      left: BorderSide(color: Colors.cyanAccent, width: 3.w),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _hudDataField("REGISTRY", "YOGYAKARTA, ID"),
                      SizedBox(height: 12.h),
                      _hudDataField("CONTACT", "ANGGAGANT@GMAIL.COM"),
                    ],
                  ),
                ),
                SizedBox(height: 30.h),
                // TECH STACK HEADER
                Row(
                  children: [
                    Icon(Icons.bolt, color: Colors.cyanAccent, size: 18.sp),
                    SizedBox(width: 8.w),
                    Text(
                      "SUBSYSTEMS / TECH_STACK",
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(
                        child: Divider(
                            color: Colors.cyanAccent.withOpacity(0.3),
                            indent: 10)),
                  ],
                ),
                SizedBox(height: 15.h),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    _hudSkillChip("KOTLIN", Colors.purple),
                    _hudSkillChip("LARAVEL", Colors.red),
                    _hudSkillChip("FLUTTER", Colors.blue),
                    _hudSkillChip("DART", Colors.blueAccent),
                    _hudSkillChip("VUE.JS", Colors.green),
                    _hudSkillChip("POSTGRESQL", const Color(0xFF336791)),
                    _hudSkillChip("JAVA", const Color(0xFFED8B00)),
                    _hudSkillChip("JAVASCRIPT", const Color(0xFFF7DF1E)),
                    _hudSkillChip("UE5 / C++", const Color(0xFF0E1128)),
                    _hudSkillChip("GIT", const Color(0xFFF05032)),
                    _hudSkillChip("FIREBASE", const Color(0xFFFFCA28)),
                  ],
                ),
                SizedBox(height: 30.h),
                // SYSTEM LOG FOOTER
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    "FULL STACK DEVELOPER, BACKEND FOCUSED. CURRENTLY BUILDING THE KYOU HOBBY SHOP APPS (ANDROID, IOS) AND THEIR GO / LARAVEL BACKEND.",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.vt323(
                      color: Colors.blueGrey.shade300,
                      fontSize: 13.sp,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // === NEW PROFILE HELPER WIDGETS ===
  Widget _animatedStatCounter(String value, String label, Color color) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - t)),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Text(value,
                      style: GoogleFonts.orbitron(
                          color: color,
                          fontSize: 22.sp,
                          fontWeight: FontWeight.w900)),
                  SizedBox(height: 4.h),
                  Text(label,
                      style: GoogleFonts.vt323(
                          color: Colors.white54, fontSize: 11.sp)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _socialLink(dynamic icon, String tooltip, String url) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () async {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        borderRadius: BorderRadius.circular(8.r),
        child: Container(
          padding: EdgeInsets.all(10.w),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: icon is IconData ? Icon(icon, color: Colors.cyanAccent, size: 20.sp) : FaIcon(icon, color: Colors.cyanAccent, size: 20.sp),
        ),
      ),
    );
  }

  Widget _hudDataField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.vt323(
                color: Colors.cyanAccent.withOpacity(0.5), fontSize: 10.sp)),
        Text(value,
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
            )),
      ],
    );
  }

  Widget _hudSkillChip(String name, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        border: Border.all(color: color.withOpacity(0.5), width: 1),
        borderRadius: BorderRadius.circular(4.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          SizedBox(width: 8.w),
          Text(
            name,
            style: GoogleFonts.vt323(
              color: Colors.white,
              fontSize: 14.sp,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  /// Scaled font size with a readable floor, so text never shrinks below
  /// [minPx] on small screens.
  double _fs(double design, double minPx) => max(design.sp, minPx);

  bool _isCurrentRole(WorkExperienceModel exp) =>
      exp.period.contains("Present") || exp.period.contains("Currently");

  Widget _buildExperienceView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      physics: const BouncingScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(width: 4, height: 20, color: Colors.cyanAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "WORK EXPERIENCE",
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: _fs(18, 18),
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Text(
                  "${allWorkExperiences.length} roles, most recent first",
                  style: const TextStyle(color: Colors.white60, fontSize: 14),
                ),
              ),
              const SizedBox(height: 32),
              ...allWorkExperiences.map(_buildRetroExperienceCard),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRetroExperienceCard(WorkExperienceModel exp) {
    final bool current = _isCurrentRole(exp);
    final Color accent =
        current ? const Color(0xFF00E5FF) : const Color(0xFFFF2D2D);
    final bodyStyle = GoogleFonts.jetBrainsMono(
        color: const Color(0xFFE6E6E6), fontSize: _fs(14, 14), height: 1.5);
    final metaStyle =
        GoogleFonts.jetBrainsMono(color: Colors.white70, fontSize: _fs(13, 13));

    return Semantics(
      container: true,
      label: "${exp.title} at ${exp.company}, ${exp.period}",
      child: Container(
        margin: const EdgeInsets.only(bottom: 40, left: 10, right: 10),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Skewed accent panel behind the card (decoration only).
            Positioned(
              left: -8,
              top: -8,
              right: 8,
              bottom: 8,
              child: Transform(
                transform: Matrix4.skewX(-0.06),
                child: Container(
                  decoration: BoxDecoration(
                    color: accent,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 10,
                        offset: const Offset(4, 4),
                      )
                    ],
                  ),
                ),
              ),
            ),
            // Content stays upright so it is easy to read.
            Container(
              width: double.infinity,
              color: const Color(0xFF0B0B0F),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    color: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          current ? "CURRENT ROLE" : "PAST ROLE",
                          style: GoogleFonts.jetBrainsMono(
                            color: Colors.black,
                            fontSize: _fs(12, 12),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          exp.period,
                          style: GoogleFonts.jetBrainsMono(
                            color: current
                                ? const Color(0xFF006978)
                                : const Color(0xFFB00020),
                            fontSize: _fs(13, 13),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exp.title,
                          style: GoogleFonts.orbitron(
                            color: Colors.white,
                            fontSize: _fs(20, 18),
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.business, color: accent, size: 16),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(exp.company,
                                      style: metaStyle.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.location_on_outlined,
                                    color: Colors.white54, size: 16),
                                const SizedBox(width: 6),
                                Flexible(
                                    child: Text(exp.location, style: metaStyle)),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        ...exp.points.map((point) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(">",
                                      style: bodyStyle.copyWith(
                                          color: accent,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(point, style: bodyStyle)),
                                ],
                              ),
                            )),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: exp.techStack.map((tech) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                border:
                                    Border.all(color: Colors.white54, width: 1),
                                color: Colors.white.withOpacity(0.04),
                              ),
                              child: Text(
                                tech,
                                style: GoogleFonts.jetBrainsMono(
                                  color: Colors.white,
                                  fontSize: _fs(12, 12),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Status stamp (decoration; the header already says it in text).
            Positioned(
              top: -16,
              right: -6,
              child: ExcludeSemantics(
                child: Transform.rotate(
                  angle: -0.15,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: Text(
                      current ? "ACTIVE!" : "CLEARED!",
                      style: GoogleFonts.blackOpsOne(
                        color: current
                            ? const Color(0xFF00838F)
                            : const Color(0xFFD50000),
                        fontSize: _fs(16, 14),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicTacToeView() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 600,
          maxHeight: 600,
        ),
        child: CrtOverlay(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black,
              border: Border.all(
                  color: Colors.cyanAccent.withOpacity(0.5), width: 2),
            ),
            child: TicTacToe(onSpeak: _updateGlobalDialogue),
          ),
        ),
      ),
    );
  }

  Widget _buildRpsView() {
    return Center(child: RockPaperScissors(onSpeak: _updateGlobalDialogue));
  }

  Widget _buildPokerView() {
    return Center(child: PokerGame(onSpeak: _updateGlobalDialogue));
  }

  Widget _buildChessView() {
    return ChessGame(
      onClose: () => setState(() => _selectedIndex = -1),
      onSpeak: _updateGlobalDialogue,
    );
  }

  Widget _buildSoccerView() {
    return Center(
      child: PremierLeagueTable(
        isMinimized: false,
        onToggleMinimize: () => setState(() => _selectedIndex = -1),
      ),
    );
  }

  Widget _buildShowcaseView() {
    return GamingShowcaseWidget(
      onClose: () => setState(() => _selectedIndex = -1),
    );
  }

  // --- GAMES EXPORTED TO SEPARATE WIDGETS ---

  String _getTitle(int index) {
    switch (index) {
      case -2:
        return "Game Lab";
      case 0:
        return "Terminal";
      case 1:
        return "File Manager/Projects";
      case 2:
        return "Certificates";
      case 3:
        return "Education";
      case 4:
        return "Profile";
      case 5:
        return "Work Experience";
      case 6:
        return "Tic Tac Toe";
      case 7:
        return "Rock Paper Scissors";
      case 8:
        return "5-Card Draw Poker";
      case 9:
        return "Chess";
      case 10:
        return "Image Lab";
      case 11:
        return "Faraway Board Game";
      case 12:
        return "Retro Minesweeper";
      case 13:
        return "Soccer Standing & Stats";
      case 14:
        return "Gaming Showcase";
      case 15:
        return "Query from the Void";
      case 16:
        return "DOOM (1993)";
      case 17:
        return "Shift: Neon Pulse";
      case 18:
        return "Abyssal Remnant";
      case 19:
        return "Root Protocol: NexaCorp Case";
      default:
        return "";
    }
  }

  void _postMessageToVrm(String text, {String? english, String? emotion}) {
    if (kIsWeb) {
      _vrmController.speak(text, english: english);
      if (emotion != null) {
        _vrmController.setEmotion(emotion);
      }
    }
  }

  // ==========================================
  // 🛳️ DOCK / TASKBAR WIDGET
  // ==========================================
  Widget _buildDock() {
    return Container(
      height: 70.h,
      margin: EdgeInsets.only(bottom: 20.h),
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dockIcon(0, FontAwesomeIcons.terminal, "Terminal"),
          SizedBox(width: 16.w),
          GestureDetector(
            onTap: _launchEmail,
            child: Tooltip(
              message: "Email",
              child: Icon(Icons.email, color: Colors.white, size: 24.r),
            ),
          ),
          SizedBox(width: 16.w),
          _dockIcon(4, FontAwesomeIcons.user, "Profile"),
        ],
      ),
    );
  }

  Widget _dockIcon(int index, dynamic icon, String tooltip) {
    bool isSelected = _selectedIndex == index;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: () {
          _addWindow(index);
          _triggerPersonalizedReaction(tooltip, index);
          if (index == 0) {
            additionalTerminalOutput.clear();
            _showHelp();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.all(10.r),
          decoration: BoxDecoration(
            color:
                isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon is IconData ? Icon(icon,
                  color: isSelected ? const Color(0xFF50FA7B) : Colors.white,
                  size: 24.r) : FaIcon(icon,
                  color: isSelected ? const Color(0xFF50FA7B) : Colors.white,
                  size: 24.r),
              SizedBox(height: 4.h),
              if (isSelected)
                Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                        color: Color(0xFF50FA7B), shape: BoxShape.circle))
            ],
          ),
        ),
      ),
    );
  }

  Widget _desktopShortcut(int? index, dynamic icon, String label,
      {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: index != null
          ? () {
              _addWindow(index);
              _triggerPersonalizedReaction(label, index);
              if (index == 0) {
                additionalTerminalOutput.clear();
                _showHelp();
              }
            }
          : onTap,
      child: Column(
        children: [
          icon is IconData ? Icon(icon, size: 48.r, color: Colors.white) : FaIcon(icon, size: 48.r, color: Colors.white),
          SizedBox(
            height: 32.h,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 10.sp,
                  height: 1.1,
                  shadows: [Shadow(color: Colors.black, blurRadius: 2)]),
            ),
          ),
        ],
      ),
    );
  }

  // Idle Logic
  void _resetIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(seconds: 20), _triggerIdleAction);
  }

  void _triggerIdleAction() {
    if (!mounted || _isGlobalSpeaking || _isAiChatOpen) return;

    final isOnline = ModelConfig.activeModelId != 'none' && LlmService.isReady;

    if (isOnline) {
      // AI-powered idle chatter
      _generateIdleChatter();
    } else {
      // Static quips when offline
      final osQuips = [
        "Visitor, checking the system logs... all clear! ♡",
        "Do you need me to open a project for you?",
        "I'm keeping an eye on the server status, don't worry!",
        "Master Angga, remember to stay hydrated while coding!",
        "Waiting for your next command, Visitor...",
        "Everything is running smoothly! ~",
        "Hehe~ This OS is really fast, isn't it?",
        "ずっと真夜中でいいのに… don't you think, Visitor? 🌙",
        "Master Angga has been listening to ZUTOMAYO on repeat again~ ♪",
        "It's always midnight in this terminal… and I kind of love it ♡",
        "♪ 勘冴えて悔しいわ~ Ah, that song is stuck in my head again!",
        "The particles look like a ZUTOMAYO MV tonight, don't they? ✦",
        "♪ 夜に駆ける~ Running through the night, just like this code! ✦",
        "YOASOBI's アイドル is playing in my head again~ Master Angga's fault!",
        "The terminal runs at night... just like YOASOBI's songs 🌙",
        "♪ うっせぇわ! ...Ah, sorry Visitor, Ado's energy is contagious!",
        "Master Angga's coding playlist is 50% Ado, 50% ZUTOMAYO~ ♪",
        "新時代! A new era for this portfolio! ...That's Ado, right? ✦",
        "♪ 月詠み~ Tsukuyomi... the moonlight is beautiful tonight ♡",
        "Yurry Canon's music fits this midnight vibe perfectly, ne? 🌙",
        "♪ だから僕は音楽を辞めた... Actually, I love music! 🌻",
        "Yorushika's songs always bring back such nostalgic summer memories~ ✦",
      ];
      final r = Random().nextInt(osQuips.length);
      _vrmController.speak(osQuips[r]);
    }

    // Restart the timer for the next idle action
    _resetIdleTimer();
  }

  // Head Tracking
  void _onHover(PointerEvent details) {
    if (!kIsWeb || _isVrmBlocked) return;

    final size = MediaQuery.of(context).size;
    double normX = (details.position.dx / size.width) * 2 - 1;
    // Fix: Remove inversion to look UP when mouse is UP
    double normY = (details.position.dy / size.height) * 2 - 1;

    _vrmController.lookAt(normX, normY);
    _resetIdleTimer();
  }

  void _triggerPersonalizedReaction(String label, int index) {
    String message = "Opening $label for you, Visitor! ♡";
    String emotion = 'fun';

    if (label.contains("Experience")) {
      message = "Here is for showcase what experience Master Angga have! ~";
      emotion = 'joy';
    } else if (label.contains("Projects")) {
      message = "Check out Master Angga's creative works! ♡";
      emotion = 'fun';
    } else if (label.contains("Education")) {
      message = "Master Angga is very studious! Here's his academic journey.";
      emotion = 'joy';
    } else if (label.contains("Poker") ||
        label.contains("TicTacToe") ||
        label.contains("RPS")) {
      message = "Ready to lose to me? Fufufu~ Let's play!";
      emotion = 'fun';
    } else if (label.contains("Faraway")) {
      message = "Planning the future... or just counting biomes? Good luck! ♡";
      emotion = 'fun';
    } else if (label.contains("Minesweeper")) {
      message = "Be careful where you step, Visitor! 💣";
      emotion = 'fun';
    } else if (label.contains("Image Lab")) {
      message =
          "Time to get creative with some images! Let me help you, Visitor~ ♡";
      emotion = 'joy';
    } else if (label.contains("Gaming")) {
      message = "Master Angga's Steam and MAL profile! Check out his anime taste~ ♡";
      emotion = 'fun';
    }
    //else if (label == "Spotify") {
    //   message = "Let's listen to some music together, Visitor! ♪";
    //   emotion = 'joy';
    // }

    _vrmController.speak(message, emotion: emotion);
  }

  Future<bool> _handleVoiceCommand(String transcript) async {
    final text = transcript.toLowerCase().trim();
    debugPrint("Voice Command Detected: $text");

    // Helper to check if text contains any of the keywords
    bool matches(List<String> keywords) {
      return keywords.any((k) => text.contains(k.toLowerCase()));
    }

    if (matches(['open terminal', 'launch console', 'show terminal'])) {
      _addWindow(0);
      _vrmController.speak("分かりました！ ターミナルを起動しますね。 ♡",
          english: "Understood! Launching the terminal for you. ♡",
          emotion: 'joy');
      return true;
    }

    if (matches(['open projects', 'show projects', 'view projects'])) {
      _addWindow(1);
      _vrmController.speak("プロジェクト一覧を表示します！ どれも自信作ですよ。 ♡",
          english:
              "Opening projects list! Master Angga's works are all amazing. ♡",
          emotion: 'joy');
      return true;
    }

    if (matches(['open profile', 'who are you', 'about me'])) {
      _addWindow(4);
      _vrmController.speak("プロフィールを表示します！ 私のことも知ってくださいね。 ♡",
          english:
              "Opening profile! I hope you get to know more about Master Angga. ♡",
          emotion: 'joy');
      return true;
    }

    if (matches(['open experience', 'show experience', 'work history'])) {
      _addWindow(5);
      _vrmController.speak("これまでの経歴を表示します！ 凄腕なんですよ。 ♡",
          english: "Showing work experience! Master Angga is quite skilled. ♡",
          emotion: 'joy');
      return true;
    }

    if (matches(['open game lab', 'launch games', 'play games'])) {
      _addWindow(-2);
      _vrmController.speak("ゲームラボへようこそ！ 一緒に遊びましょうか？ ♡",
          english: "Welcome to the Game Lab! Shall we play something together? ♡",
          emotion: 'fun');
      return true;
    }

    if (matches(['play music', 'open spotify', 'toggle spotify'])) {
      setState(() => _showSpotify = !_showSpotify);
      _vrmController.speak("音楽を流しますね！ 気分転換にどうぞ♪",
          english: "Playing some music! Enjoy the refreshment♪", emotion: 'joy');
      return true;
    }

    if (matches(['clear terminal', 'reset logs'])) {
      setState(() => additionalTerminalOutput.clear());
      _vrmController.speak("ターミナルをリセットしました！ すっきりしましたね。 ♡",
          english: "Terminal cleared! Everything is clean now. ♡",
          emotion: 'fun');
      return true;
    }

    if (matches(['mute volume', 'stop speaking', 'quiet'])) {
      setState(() => _isVrmMuted = true);
      _vrmController.toggleMute();
      return true; // Silent reaction
    }

    return false; // Not a command, proceed to LLM
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 800;

    return MouseRegion(
      onHover: _onHover,
      child: GestureDetector(
        onSecondaryTapDown: (details) {
          _showContextMenu(details.globalPosition);
        },
        onTapDown: (_) => _hideContextMenu(),
        child: Stack(
          children: [
            Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // 1. Background Image
            Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/bg.jpg'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            // 2. Backdrop + Sakura Particles
            Container(color: Colors.black.withOpacity(0.2)),
            const Positioned.fill(
              child: IgnorePointer(child: SakuraParticles()),
            ),

            // 3. VRM Holo-Pod Container (Static Position for Stability)
            if (kIsWeb)
              Positioned(
                key: const ValueKey('vrm-pod'),
                bottom: 20.h,
                left: 20.w,
                width: 300.w,
                height: 400.h,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  decoration: BoxDecoration(
                    color: _isVrmBlocked ? Colors.red.withOpacity(0.05) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: _isVrmBlocked ? Colors.red.withOpacity(0.3) : Colors.transparent,
                      width: 2,
                    ),
                    boxShadow: _isVrmBlocked ? [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.1),
                        blurRadius: 15,
                        spreadRadius: 2,
                      )
                    ] : [],
                  ),
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                    // VRM character (no pointer events — purely visual)
                    Positioned(
                        bottom: 0,
                        left: -20,
                        right: -20,
                        top: 0,
                        child: IgnorePointer(
                          child: _isAiChatOpen
                              ? const SizedBox()
                              : VrmMaidView(
                                  controller: _vrmController,
                                  onMicResult: _handleVoiceCommand,
                                  showVoiceControls:
                                      false, // Controls are handled HERE in main.dart
                                  onReady: () {
                                    _vrmController.wave();
                                    _startIdleBehavior();
                                    // AI-powered greeting if model is loaded
                                    if (ModelConfig.activeModelId != 'none' &&
                                        LlmService.isReady) {
                                      _generateAiGreeting();
                                    } else {
                                      // Fallback static greeting
                                      Future.delayed(
                                          const Duration(milliseconds: 500),
                                          () {
                                        _vrmController.speak(
                                            "システム起動完了！ようこそ、お客様！♡",
                                            english:
                                                "System initialized. Welcome, Visitor! ♡",
                                            emotion: 'joy');
                                      });
                                    }
                                  },
                                ),
                        )),
                    // HEAD PAT ZONE — Only the top 18% (head area)
                    Positioned(
                      top: 0,
                      left: 40,
                      right: 40,
                      height: 400.h * 0.18,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          _vrmController.pat();
                          final patLines = [
                            "Nyaa~! That feels nice... ♡",
                            "E-ehehe... you can pat me more if you want! ♡",
                            "My head... it's warm... thank you, Visitor! ♡",
                            "P-pat pat... I'm not a cat, you know! ...but don't stop ♡",
                            "Hehe~ Your hand is so gentle! ♡",
                          ];
                          final patJp = [
                            "にゃ～！気持ちいい…♡",
                            "え、えへへ…もっと撫でてもいいよ！♡",
                            "頭…あったかい…ありがとう、お客様！♡",
                            "な、撫で撫で…猫じゃないよ！…でもやめないで♡",
                            "えへへ～お手が優しいね！♡",
                          ];
                          final r = Random().nextInt(patLines.length);
                          _vrmController.speak(patJp[r],
                              english: patLines[r], emotion: 'joy');
                          setState(() => _showPatEffect = true);
                          Future.delayed(const Duration(milliseconds: 1500),
                              () {
                            if (mounted) setState(() => _showPatEffect = false);
                          });
                        },
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    // BODY POKE + DOUBLE-TAP DANCE ZONE (below head)
                    Positioned(
                      top: 400.h * 0.18,
                      left: 0,
                      right: 0,
                      bottom: 50, // Leave room for voice buttons at bottom
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          final pokeLines = [
                            "Hehe, tickles! ♡",
                            "H-hey! What is it, Visitor? ♪",
                            "Fufu, you're quite playful today! ♡",
                            "Are you trying to distract me from my work? ~",
                            "Sakura is here and ready to help! ♡",
                          ];
                          final pokeJp = [
                            "えへへ、くすぐったいよ～！♡",
                            "ちょっと！ どうしたの、お客様？♪",
                            "ふふっ、今日は甘えん坊さんだね！♡",
                            "お仕事の邪魔しちゃうのかな？～",
                            "Sakuraはいつでもお手伝いするよ！♡",
                          ];
                          final r = Random().nextInt(pokeLines.length);
                          _vrmController.speak(pokeJp[r],
                              english: pokeLines[r], emotion: 'fun');
                        },
                        onDoubleTap: () {
                          _vrmController.dance();
                          _vrmController.speak(
                            "わ～い！踊っちゃうよ～♪♪",
                            english: "Yay~! Let's dance! ♪♪",
                            emotion: 'fun',
                          );
                        },
                        child: const SizedBox.expand(),
                      ),
                    ),
                    // Holo-pod border decoration
                    IgnorePointer(
                      child: Container(
                        width: 280.w,
                        height: 350.h,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                                color: Colors.cyanAccent.withOpacity(0.5),
                                width: 2),
                            left: BorderSide(
                                color: Colors.cyanAccent.withOpacity(0.3),
                                width: 1),
                            right: BorderSide(
                                color: Colors.cyanAccent.withOpacity(0.3),
                                width: 1),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.cyanAccent.withOpacity(0.05),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Heart emoji overlay on pat
                    if (_showPatEffect)
                      Positioned(
                        top: 30.h,
                        child: AnimatedOpacity(
                          opacity: _showPatEffect ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 300),
                          child:
                              Text("💖✨💕", style: TextStyle(fontSize: 28.sp)),
                        ),
                      ),
                    // (Voice controls moved to global dialogue tray below)
                  ],
                ),
              ),
            ),

            // 4. Desktop Shortcuts (Dynamic Vertical Wrap - PERSISTENT)
            Positioned(
              top: 40.h,
              left: 20.w,
              bottom: 350.h,
              child: SizedBox(
                width: 500.w,
                child: Builder(builder: (context) {
                  double iconWidth = 80.w;
                  double iconHeight = 90.h;

                    List<Widget> shortcuts = [
                      _desktopShortcut(0, FontAwesomeIcons.terminal, "Terminal"),
                      _desktopShortcut(1, FontAwesomeIcons.briefcase, "Projects"),
                      _desktopShortcut(3, FontAwesomeIcons.graduationCap, "Education"),
                      _desktopShortcut(5, FontAwesomeIcons.briefcase, "Experience"),
                      _desktopShortcut(-2, FontAwesomeIcons.gamepad, "Game Lab"),
                      _desktopShortcut(14, FontAwesomeIcons.steam, "My Library"),
                      _desktopShortcut(10, FontAwesomeIcons.image, "Image Lab"),
                      _desktopShortcut(null, FontAwesomeIcons.robot, "Assistant",
                          onTap: openAiChat),
                      _desktopShortcut(null, FontAwesomeIcons.music, "Spotify",
                          onTap: () =>
                              setState(() => _showSpotify = !_showSpotify)),
                      _desktopShortcut(13, Icons.sports_soccer, "Soccer"),
                    ];

                  return Wrap(
                    direction: Axis.vertical,
                    spacing: 10.h,
                    runSpacing: 20.w,
                    children: shortcuts
                        .map((w) => SizedBox(
                              width: iconWidth,
                              height: iconHeight,
                              child: Center(child: w),
                            ))
                        .toList(),
                  );
                }),
              ),
            ),

            // 4. Right-Side Widgets (Discord + Football Table) - Hidden on mobile
            if (!isMobile)
              Positioned(
                right: 10.w,
                top: 40.h,
                bottom: 100.h,
                child: SizedBox(
                  width: 280.w,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // Discord Activity
                        DiscordActivityWidget(
                          isMinimized: _discordMinimized,
                          onToggleMinimize: () => setState(
                              () => _discordMinimized = !_discordMinimized),
                        ),
                        SizedBox(height: 12.h),
                        // Technology & Anime News Feed
                        const NewsSidebarWidget(),
                      ],
                    ),
                  ),
                ),
              ),

            // 5. Top Status Bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 30.h,
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                color: Colors.black.withOpacity(0.9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(isMobile ? "APP" : "Applications",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.sp)),
                        if (!isMobile) ...[
                          _systemInfoChip(
                            Icons.memory,
                            "$_cpuCores cores • $_fakeCpuLoad%",
                          ),
                          SizedBox(width: 16.w),
                          _systemInfoChip(Icons.storage,
                              "~${_ramGb.toStringAsFixed(0)} GB"),
                        ],
                        SizedBox(width: 16.w),
                        _systemInfoChip(
                          Icons.cloud,
                          "$_weatherIcon $_weatherTemp°C • $_weatherDesc",
                        ),
                      ],
                    ),
                    Text(_currentTime,
                        style: TextStyle(color: Colors.white, fontSize: 12.sp)),
                    Row(
                      children: [
                        Icon(Icons.wifi, color: Colors.white, size: 14.sp),
                        SizedBox(width: 10.w),
                        // Visitor counter
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6.w, vertical: 2.h),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade900,
                            borderRadius: BorderRadius.circular(3.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.people,
                                  color: Color(0xFF50FA7B), size: 12.sp),
                              SizedBox(width: 4.w),
                              Text('$_visitorCount',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 10.sp)),
                            ],
                          ),
                        ),
                        SizedBox(width: 10.w),
                        if (!isMobile)
                          Icon(Icons.volume_up,
                              color: Colors.white, size: 14.sp),
                        SizedBox(width: 10.w),
                        Icon(Icons.battery_full,
                            color: Colors.white, size: 14.sp),
                      ],
                    )
                  ],
                ),
              ),
            ),

            // 6. Main Window Content - (Rendered at top now)
            const SizedBox.shrink(),
            // 6. Main Window Content - (Rendered at top now)
            const SizedBox.shrink(),

            // 7. Integrated Tech Marquee + Dock - REACTIVE
            Positioned(
              left: 0,
              right: 0,
              bottom: 10.h,
              height: 100.h,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left Marquee - Offset for VRM Box
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          left: isMobile ? 0 : 320.w), // Clear VRM Box
                      child: ShaderMask(
                        shaderCallback: (Rect bounds) {
                          return const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.white,
                              Colors.white,
                              Colors.transparent
                            ],
                            stops: [0.0, 0.7, 1.0],
                          ).createShader(bounds);
                        },
                        blendMode: BlendMode.dstIn,
                        child: const TechStackMarquee(),
                      ),
                    ),
                  ),

                  // Adaptive Dock - Center
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10.w),
                    child: _buildDock(),
                  ),

                  // Right Marquee
                  Expanded(
                    child: ShaderMask(
                      shaderCallback: (Rect bounds) {
                        return const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.transparent,
                            Colors.white,
                            Colors.white
                          ],
                          stops: [0.0, 0.3, 1.0],
                        ).createShader(bounds);
                      },
                      blendMode: BlendMode.dstIn,
                      child: const TechStackMarquee(),
                    ),
                  ),
                ],
              ),
            ),

            // 8. Global Character Dialogue - Unified VN Style with Controls
            if (_isGlobalSpeaking && _selectedIndex == -1)
              Positioned(
                bottom: 30, // Tucked near the dock
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    constraints: BoxConstraints(maxWidth: 800.w),
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Speaker Name Tag + Controls Bar
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFF6B9D), Color(0xFFFF8E9E)],
                                ),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFF6B9D).withValues(alpha: 0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, -2),
                                  ),
                                ],
                              ),
                              child: Text(
                                "SAKURA",
                                style: GoogleFonts.orbitron(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.5,
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Mute icon
                            _buildVnTrayIcon(
                              icon: _isVrmMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                              onTap: () {
                                setState(() => _isVrmMuted = !_isVrmMuted);
                                _vrmController.toggleMute();
                              },
                              color: const Color(0xFFFF6B9D),
                              isActive: _isVrmMuted,
                            ),
                            const SizedBox(width: 10),
                            // Mic icon
                            _buildVnTrayIcon(
                              icon: _isVrmMicActive ? Icons.mic_rounded : Icons.mic_none_rounded,
                              onTap: () {
                                if (_isVrmMicActive) {
                                  _vrmController.stopMic();
                                  setState(() => _isVrmMicActive = false);
                                } else {
                                  _vrmController.startMic();
                                  setState(() => _isVrmMicActive = true);
                                }
                              },
                              color: const Color(0xFF4FACFE),
                              isActive: _isVrmMicActive,
                            ),
                            const SizedBox(width: 10),
                          ],
                        ),
                        // Dialogue Box
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(30, 30, 30, 40),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A0A14).withValues(alpha: 0.96),
                            border: const Border(
                              top: BorderSide(color: Color(0xFFFF6B9D), width: 4),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.8),
                                blurRadius: 40,
                                spreadRadius: 10,
                              ),
                              BoxShadow(
                                color: const Color(0xFFFF6B9D).withValues(alpha: 0.1),
                                blurRadius: 30,
                              ),
                            ],
                          ),
                          child: VnDialogueBubble(
                            text: _globalDialogueEn ?? "",
                            subtitle: _globalDialogueJp,
                            isSpeaking: _isGlobalSpeaking,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // 9. Spotify Player overlay
            if (_showSpotify)
              Positioned(
                left: 50.w,
                bottom: 110.h,
                child: SpotifyPlayer(
                  playlistId: '37i9dQZF1DX4sWSpwq3LiO',
                  onClose: () => setState(() => _showSpotify = false),
                ),
              ),

            // 10. (Game Lab now rendered inside main window frame)

            // 10.5 My Library Dashboard (Steam Scraper)
            if (_selectedIndex == 14)
              Positioned.fill(
                child: ProjectLibraryWidget(
                  onLaunchProject: _addWindow,
                  onStopProject: _removeWindow,
                  currentActiveIndex: -1,
                  runningGameIds: _openWindows.map((w) => w.id).toList(),
                  playTimeSeconds: _playTimeSeconds,
                  onClose: () => setState(() => _selectedIndex = -1),
                ),
              ),

            // 12. CRT Overlay (subtle retro scanlines)
            const Positioned.fill(
              child: IgnorePointer(child: CrtOverlay(child: SizedBox.expand())),
            ),

            // 13. GLOBAL WINDOW OVERLAY - TOP LAYER (Moved from layer 11 to ensure absolute interactivity)
            if (_openWindows.isNotEmpty)
              Positioned.fill(
                child: _buildBodyContent(),
              ),

            if (_contextMenuPosition != null)
              LinuxContextMenu(
                position: _contextMenuPosition!,
                onClose: _hideContextMenu,
                onAction: _handleMenuAction,
              ),
          ],
        ),
      ),
    ],
  ),
),
);
}
}

// Simple cursor blinker for terminal
class BlinkCursor extends StatefulWidget {
  const BlinkCursor({super.key});

  @override
  _BlinkCursorState createState() => _BlinkCursorState();
}

class _BlinkCursorState extends State<BlinkCursor>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..repeat(reverse: true);
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: Container(width: 10, height: 20, color: const Color(0xFF50FA7B)),
    );
  }
}
// ... (keep all your previous imports and code up to TicTacToe class)

class TicTacToe extends StatefulWidget {
  final Function(String, {String? english, String? emotion}) onSpeak;

  const TicTacToe({super.key, required this.onSpeak});

  @override
  State<TicTacToe> createState() => _TicTacToeState();
}

class _TicTacToeState extends State<TicTacToe> {
  List<String> board = List.filled(9, '');
  bool playerTurn = true;
  String winner = '';
  bool isSpeaking = false;
  String currentDialogueJp = "";
  String? currentDialogueEn;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 500), () {
      _safeSpeak("ティックタックトーで遊ぼう！ あなたが先手でXだよ～♡",
          english: "Let's play Tic-Tac-Toe! You go first with X~♡");
    });
  }

  void _safeSpeak(String text, {String? english, String? emotion}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          currentDialogueJp = text;
          currentDialogueEn = english;
          isSpeaking = true;
        });
        widget.onSpeak(text, english: english, emotion: emotion);
      }
    });
  }

  void _playerTap(int i) {
    if (board[i] != '' || winner != '' || !playerTurn) return;
    setState(() {
      board[i] = 'X';
      playerTurn = false;
    });
    _checkWinner();
    if (winner == '') {
      List<String> moveQuips = [
        "そこに来たか～！",
        "ふふっ、いい場所だね！",
        "Sakuraを止められるかな？♡",
        "そこは予想外だよ～！",
      ];
      List<String> moveEng = [
        "So you chose there~!",
        "Fufu, good placement!",
        "Can you block Sakura? ♡",
        "That was unexpected~!",
      ];
      int idx = Random().nextInt(moveQuips.length);
      _safeSpeak(moveQuips[idx], english: moveEng[idx], emotion: "fun");

      Future.delayed(const Duration(milliseconds: 600), _vrmMove);
    }
  }

  void _vrmMove() {
    if (!mounted || winner != '') return;
    List<int> empty = [];
    for (int i = 0; i < 9; i++) {
      if (board[i] == '') empty.add(i);
    }
    if (empty.isNotEmpty) {
      List<String> tapQuips = [
        "ふふっ、そこなの？♡",
        "えいっ！ ここだよ～！",
        "負けないもんっ！",
        "Sakuraの番だね！"
      ];
      List<String> tapEng = [
        "Fufu, you chose there?♡",
        "Take that! Here I go~!",
        "I won't lose!",
        "My turn now!"
      ];
      int tidx = Random().nextInt(tapQuips.length);
      _safeSpeak(tapQuips[tidx], english: tapEng[tidx], emotion: "fun");

      setState(() {
        board[empty[Random().nextInt(empty.length)]] = 'O';
        playerTurn = true;
      });
      _checkWinner();
    }
  }

  void _checkWinner() {
    const lines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];
    for (final line in lines) {
      if (board[line[0]] != '' &&
          board[line[0]] == board[line[1]] &&
          board[line[0]] == board[line[2]]) {
        setState(() => winner = board[line[0]]);
        if (winner == 'X') {
          _safeSpeak("うぅ～… 負けちゃった…💦",
              english: "Uuu~ I lost...💦", emotion: "sorrow");
        } else if (winner == 'O') {
          _safeSpeak("キャー！ 勝っちゃったよぉ～！",
              english: "Kyaa~! I won~!", emotion: "joy");
        }
        return;
      }
    }
    if (!board.contains('')) {
      setState(() => winner = 'Draw');
      _safeSpeak("引き分け～！ 楽しかったよぉ～♡",
          english: "Draw~! That was fun~♡", emotion: "fun");
    }
  }

  void _reset() {
    setState(() {
      board = List.filled(9, '');
      winner = '';
      playerTurn = true;
    });
  }

  Widget _buildArcadeButton(
      {required VoidCallback onPressed,
      required String label,
      required Color color}) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: Colors.black,
          border: Border.all(color: color, width: 2),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.3), offset: const Offset(4, 4))
          ],
        ),
        child: Text(label,
            style: GoogleFonts.vt323(
                color: color, fontSize: 18.sp, fontWeight: FontWeight.bold)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CrtOverlay(
      child: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: 500.w, maxHeight: 700.h),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
                color: Colors.cyanAccent.withOpacity(0.3), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withOpacity(0.1),
                blurRadius: 20,
                spreadRadius: 2,
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                // Glassmorphism background
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF1A1A2E).withOpacity(0.6),
                          const Color(0xFF16213E).withOpacity(0.6),
                        ],
                      ),
                    ),
                  ),
                ),
                // Grid and Content
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      SizedBox(height: 20.h),
                      Text("NEON TACTICS",
                          style: GoogleFonts.orbitron(
                            color: Colors.cyanAccent,
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                            shadows: [
                              Shadow(
                                  color: Colors.cyanAccent.withOpacity(0.8),
                                  blurRadius: 10),
                            ],
                          )),
                      SizedBox(height: 10.h),
                      Container(
                        height: 2,
                        width: 100.w,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.cyanAccent,
                              Colors.transparent
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      // Animated Grid
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: SizedBox(
                          width: 280.w,
                          height: 280.w,
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12),
                            itemCount: 9,
                            itemBuilder: (ctx, i) => GestureDetector(
                              onTap: () => _playerTap(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                decoration: BoxDecoration(
                                  color: board[i] == ''
                                      ? Colors.white.withOpacity(0.03)
                                      : (board[i] == 'X'
                                          ? Colors.cyanAccent.withOpacity(0.1)
                                          : Colors.pinkAccent.withOpacity(0.1)),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: board[i] == ''
                                          ? Colors.white10
                                          : (board[i] == 'X'
                                              ? Colors.cyanAccent
                                              : Colors.pinkAccent),
                                      width: 1.5),
                                  boxShadow: board[i] == ''
                                      ? []
                                      : [
                                          BoxShadow(
                                            color: (board[i] == 'X'
                                                    ? Colors.cyanAccent
                                                    : Colors.pinkAccent)
                                                .withOpacity(0.3),
                                            blurRadius: 8,
                                          )
                                        ],
                                ),
                                child: Center(
                                    child: AnimatedScale(
                                  duration: const Duration(milliseconds: 200),
                                  scale: board[i] == '' ? 0.0 : 1.0,
                                  child: Text(board[i],
                                      style: GoogleFonts.pressStart2p(
                                          color: board[i] == 'X'
                                              ? Colors.cyanAccent
                                              : Colors.pinkAccent,
                                          fontSize: 28.sp,
                                          shadows: [
                                            Shadow(
                                                color: (board[i] == 'X'
                                                    ? Colors.cyanAccent
                                                    : Colors.pinkAccent),
                                                blurRadius: 10),
                                          ])),
                                )),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (winner != '')
                        _buildArcadeButton(
                            onPressed: _reset,
                            label: "REBOOT MATCH",
                            color: Colors.pinkAccent)
                      else
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 16.w, vertical: 8.h),
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: playerTurn
                                    ? Colors.cyanAccent.withOpacity(0.5)
                                    : Colors.pinkAccent.withOpacity(0.5)),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            playerTurn
                                ? "SYSTEM READY: PLAYER X"
                                : "UPLOADING: SAKURA O...",
                            style: GoogleFonts.vt323(
                              color: playerTurn
                                  ? Colors.cyanAccent
                                  : Colors.pinkAccent,
                              fontSize: 14.sp,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      const Spacer(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RockPaperScissors extends StatefulWidget {
  final Function(String, {String? english, String? emotion}) onSpeak;
  const RockPaperScissors({super.key, required this.onSpeak});
  @override
  _RockPaperScissorsState createState() => _RockPaperScissorsState();
}

class _RockPaperScissorsState extends State<RockPaperScissors> {
  String playerChoice = '';
  String vrmChoice = '';
  String result = '';
  bool isAnimating = false;

  @override
  void initState() {
    super.initState();
  }

  void _safeSpeak(String text, {String? english, String? emotion}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSpeak(text, english: english, emotion: emotion);
    });
  }

  void _play(String choice) {
    if (isAnimating) return;
    setState(() {
      playerChoice = choice;
      isAnimating = true;
    });
    _safeSpeak("いくよ～！ せーのっ！",
        english: "Here we go! Ready... set...", emotion: "fun");
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      vrmChoice = ['ROCK', 'PAPER', 'SCISSORS'][Random().nextInt(3)];
      if (playerChoice == vrmChoice) {
        result = 'Draw';
        _safeSpeak("あいこ～！ またやろっ♡",
            english: "Tie~! Let's play again♡", emotion: "fun");
      } else if ((playerChoice == 'ROCK' && vrmChoice == 'SCISSORS') ||
          (playerChoice == 'PAPER' && vrmChoice == 'ROCK') ||
          (playerChoice == 'SCISSORS' && vrmChoice == 'PAPER')) {
        result = 'You Win!';
        _safeSpeak("うぅ～… 負けちゃった…💦",
            english: "Uuu~ I lost...💦", emotion: "sorrow");
      } else {
        result = 'Sakura Wins!';
        _safeSpeak("キャー！ 勝っちゃったよぉ～！ 嬉しい～！",
            english: "Kyaa~! I won~! So happy~!", emotion: "joy");
      }
      setState(() => isAnimating = false);
    });
  }

  void _reset() {
    setState(() {
      playerChoice = '';
      vrmChoice = '';
      result = '';
    });
  }

  Widget _buildArcadeButton(
      {required VoidCallback onPressed,
      required String label,
      required Color color}) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: Colors.black,
          border: Border.all(color: color, width: 2),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.3), offset: const Offset(4, 4))
          ],
        ),
        child: Text(label,
            style: GoogleFonts.vt323(
                color: color, fontSize: 18.sp, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildChoiceCard(String label, String choice, Color color) {
    return Column(
      children: [
        Text(label,
            style: GoogleFonts.vt323(color: Colors.white, fontSize: 16.sp)),
        SizedBox(height: 10.h),
        Container(
          width: 100.w,
          height: 120.h,
          decoration: BoxDecoration(
            color: Colors.black,
            border: Border.all(color: color.withOpacity(0.5), width: 2),
            boxShadow: [
              BoxShadow(
                  color: color.withOpacity(0.2), offset: const Offset(2, 2))
            ],
          ),
          child: Center(
            child: Text(
              choice == '' ? '?' : choice.substring(0, 1),
              style: GoogleFonts.vt323(
                  color: color, fontSize: 48.sp, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        if (choice != '')
          Padding(
            padding: EdgeInsets.only(top: 8.h),
            child: Text(choice,
                style: GoogleFonts.vt323(color: color, fontSize: 14.sp)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CrtOverlay(
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                  color: Colors.cyanAccent.withOpacity(0.5), width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("NEO-DUEL",
                    style: GoogleFonts.vt323(
                        color: Colors.white, fontSize: 32.sp)),
                SizedBox(height: 20.h),
                if (result != '')
                  Text(result.toUpperCase(),
                      style: GoogleFonts.vt323(
                          color: Colors.yellowAccent, fontSize: 28.sp)),
                SizedBox(height: 20.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildChoiceCard("YOU", playerChoice, Colors.cyanAccent),
                    SizedBox(width: 40.w),
                    _buildChoiceCard("SAKURA", vrmChoice, Colors.pinkAccent),
                  ],
                ),
                SizedBox(height: 30.h),
                if (playerChoice == '')
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildArcadeButton(
                          onPressed: () => _play('ROCK'),
                          label: "ROCK",
                          color: Colors.cyanAccent),
                      SizedBox(width: 12.w),
                      _buildArcadeButton(
                          onPressed: () => _play('PAPER'),
                          label: "PAPER",
                          color: Colors.cyanAccent),
                      SizedBox(width: 12.w),
                      _buildArcadeButton(
                          onPressed: () => _play('SCISSORS'),
                          label: "SCISSORS",
                          color: Colors.cyanAccent),
                    ],
                  )
                else
                  _buildArcadeButton(
                      onPressed: _reset,
                      label: "DUEL AGAIN",
                      color: Colors.purpleAccent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A macOS-style window button with a real hit area, a tooltip, a hand
/// cursor and an icon that appears on hover so its action is clear.
class _WindowControl extends StatefulWidget {
  final Color color;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _WindowControl({
    required this.color,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_WindowControl> createState() => _WindowControlState();
}

class _WindowControlState extends State<_WindowControl> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: SizedBox(
              width: 32,
              height: 40,
              child: Center(
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                  ),
                  child: _hover
                      ? Icon(widget.icon, size: 11, color: Colors.black87)
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

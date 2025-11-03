import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../data/ia_questions.dart';
import 'profile_screen.dart';
import 'main_menu.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [];
  bool _isThinking = false;
  bool _isTyping = false;
  bool _showABCButtons = false;
  bool _showSkipButton = false;

  final Random _rng = Random();
  late List<IAQuestion> _questions;
  int _currentIndex = 0;

  final Map<String, int> _profilePoints = {
    "control": 0,
    "equilibrio": 0,
    "impulso": 0,
  };

  String? _name;
  int? _age;
  double? _hoursPerWeek;
  String? _gender;
  String? _openAnswer;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _checkIfCompleted();
  }

  @override
  void dispose() {
    _controller.dispose();
    _inputFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkIfCompleted() async {
    await Hive.initFlutter();
    final box = await Hive.openBox('userData');

    if (box.get('completedQuestions', defaultValue: false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ProfileScreen()),
        );
      });
    } else {
      _startIntro();
    }
  }

  Future<void> _startIntro() async {
    await _sendBot(
        "Hola 👋 Soy Quitok, tu espacio para entender cómo usas TikTok.");
    await _sendBot("Antes de empezar, quiero conocerte un poco.");
    await _sendBot("¿Cómo te llamas?");
  }

  Future<void> _sendBot(String text, {bool typing = true}) async {
    setState(() {
      _isThinking = true;
      _isTyping = false;
    });

    await Future.delayed(Duration(milliseconds: 700 + _rng.nextInt(700)));

    if (typing) {
      setState(() {
        _isThinking = false;
        _isTyping = true;
      });

      String currentText = "";
      for (int i = 0; i < text.length; i++) {
        await Future.delayed(const Duration(milliseconds: 20));
        setState(() {
          currentText = text.substring(0, i + 1);
          if (_messages.isNotEmpty && _messages.last['isUser'] == false) {
            _messages.last['text'] = currentText;
          } else {
            _messages.add({'text': currentText, 'isUser': false});
          }
        });
        _scrollToBottom();
      }
    } else {
      setState(() {
        _messages.add({'text': text, 'isUser': false});
      });
      _scrollToBottom();
    }

    setState(() {
      _isThinking = false;
      _isTyping = false;
    });
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 60), () {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _sendUser(String text) {
    final cleaned = text.replaceAll('\r', '').trim();
    if (cleaned.isEmpty) return;

    setState(() {
      _messages.add({'text': cleaned, 'isUser': true});
    });
    _controller.clear();
    _scrollToBottom();
    _nextStep(cleaned);
  }

  Future<void> _nextStep(String input) async {
    final box = Hive.box('userData');

    switch (_step) {
      case 0:
        _name = input;
        box.put('name', _name);
        await _sendBot("Encantado, $_name 🌿 ¿Cuántos años tienes?");
        _step = 1;
        break;

      case 1:
        _age = int.tryParse(input) ?? 0;
        box.put('age', _age);
        await _sendBot(
            "Gracias. ¿Con qué género te identificas? (masculino / femenino / prefiero no decirlo)");
        _step = 2;
        break;

      case 2:
        _gender = input.toLowerCase();
        box.put('gender', _gender);
        await _sendBot("¿Cuántas horas crees que usas TikTok a la semana?");
        _step = 3;
        break;

      case 3:
        _hoursPerWeek = double.tryParse(input) ?? 0;
        box.put('hoursPerWeek', _hoursPerWeek);
        await _sendBot(
            "Perfecto. Si quieres, puedo hacerte unas preguntas cortas para personalizar tu experiencia. ¿Quieres hacerlas ahora? (sí / no)");
        _step = 4;
        break;

      case 4:
        if (input.toLowerCase().contains('no')) {
          await _sendBot(
              "Sin problema. Podrás hacerlo más tarde desde el menú 💜");
          await _finishChat();
        } else {
          await _sendBot("Genial, te haré 5 preguntas breves y reflexivas.");
          _questions = getRandomBatch(n: 5, rng: _rng);
          _currentIndex = 0;
          _step = 10;
          setState(() => _showSkipButton = true);
          await Future.delayed(const Duration(seconds: 1));
          await _askCurrentQuestion();
        }
        break;

      case 10:
        _recordAnswer(input);
        _currentIndex++;
        if (_currentIndex < _questions.length) {
          await _askCurrentQuestion();
        } else {
          setState(() => _showABCButtons = false);
          await _sendBot("Última pregunta 🌱");
          await _sendBot(
              "¿Por qué crees que te serviría reducir el uso de TikTok?");
          _step = 20;
        }
        break;

      case 20:
        _openAnswer = input;
        await _respondToOpenAnswer(input, box);
        break;
    }
  }

  Future<void> _askCurrentQuestion() async {
    final q = _questions[_currentIndex].shuffled(_rng);
    String questionText = q.question;

    if (_gender == 'masculino')
      questionText = questionText.replaceAll('@', 'o');
    else if (_gender == 'femenino')
      questionText = questionText.replaceAll('@', 'a');
    else
      questionText = questionText.replaceAll('@', 'e');

    await _sendBot(questionText);
    setState(() => _showABCButtons = true);
    await _sendBot("A) ${q.optionA}\nB) ${q.optionB}\nC) ${q.optionC}",
        typing: false);
  }

  Future<void> _respondToOpenAnswer(String input, Box box) async {
    if (input.length > 100) {
      final keywords = {
        'estudi': 'Parece que quieres concentrarte más en tus estudios 📚.',
        'ansiedad':
            'Reducir pantallas puede ayudarte a estar más tranquilo 💜.',
        'motivación': 'La motivación va y viene, pero tu compromiso queda 🌿.',
        'sueñ': 'Dormir bien es clave para sentirte mejor 😴.',
        'estrés': 'Estás dando un paso para cuidarte, y eso vale mucho 💪.',
        'proyecto': 'Tienes metas claras, y eso es inspirador ✨.',
        'tiempo': 'Estás aprendiendo a usar tu tiempo mejor ⏳.',
        'descans': 'El descanso también es productividad 🕊️.',
      };

      String? found;
      for (final k in keywords.keys) {
        if (input.toLowerCase().contains(k)) {
          found = keywords[k];
          break;
        }
      }

      await _sendBot(found ?? "Gracias por confiarme algo tan personal 💜.");
    } else {
      final result = OpenTextAnalyzer.analyze(input);
      box.put('userProfileType', result.persona.name);
      box.put('userMotivationHint', result.message);
      await _sendBot(result.message);
    }

    box.put('completedQuestions', true);
    await _finishChat();
  }

  void _recordAnswer(String input) {
    final answer = input.toLowerCase();
    final q = _questions[_currentIndex];
    String? val;
    if (answer.contains('a')) val = q.valueA;
    if (answer.contains('b')) val = q.valueB;
    if (answer.contains('c')) val = q.valueC;
    if (val != null && _profilePoints.containsKey(val)) {
      _profilePoints[val] = _profilePoints[val]! + 1;
    }
  }

  Future<void> _finishChat() async {
    await _sendBot("Gracias por compartir, $_name 💜");
    await _sendBot("Me alegra que hayas dado este paso.");
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainMenu()),
    );
  }

  // Gestión teclado: Enter envía / Shift+Enter hace salto de línea
  void _handleRawKey(RawKeyEvent event) {
    if (event is! RawKeyDownEvent) return;

    final isEnter = event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;

    if (!isEnter) return;

    if (event.isShiftPressed) {
      final sel = _controller.selection;
      final text = _controller.text;
      final start = sel.start.clamp(0, text.length);
      final end = sel.end.clamp(0, text.length);
      final newText = text.replaceRange(start, end, '\n');
      _controller.text = newText;
      _controller.selection = TextSelection.collapsed(offset: start + 1);
      _scrollToBottom();
    } else {
      final toSend =
          _controller.text.replaceAll('\r', '').replaceAll('\n', ' ').trim();
      if (toSend.isNotEmpty) {
        _sendUser(toSend);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1528),
      appBar: AppBar(
        backgroundColor: Colors.purpleAccent.shade100,
        title: const Text('Quitok 💬', style: TextStyle(color: Colors.white)),
        actions: [
          if (_showSkipButton)
            IconButton(
              icon: const Icon(Icons.skip_next, color: Colors.white),
              tooltip: "Omitir preguntas",
              onPressed: () async {
                await _sendBot("Perfecto, puedes responderlas más tarde 💜");
                await _finishChat();
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isThinking || _isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: _isThinking
                        ? const Text("...",
                            style:
                                TextStyle(color: Colors.white54, fontSize: 20))
                        : const SizedBox(),
                  );
                }
                final msg = _messages[index];
                final isUser = msg['isUser'] as bool;
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser
                          ? Colors.purpleAccent.shade100
                          : Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      msg['text'],
                      style: TextStyle(
                        color: isUser ? Colors.black : Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          if (_showABCButtons)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildOptionButton("A"),
                  _buildOptionButton("B"),
                  _buildOptionButton("C"),
                ],
              ),
            ),

          // INPUT CORREGIDO 👇
          Container(
            color: Colors.black12,
            padding: const EdgeInsets.all(8),
            child: RawKeyboardListener(
              focusNode: FocusNode(), // ✅ corregido
              onKey: _handleRawKey,
              child: Row(
                children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 150),
                      child: Scrollbar(
                        child: TextField(
                          controller: _controller,
                          focusNode: _inputFocus,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText:
                                "Escribe aquí… (Enter envía, Shift+Enter salta de línea)",
                            hintStyle: TextStyle(color: Colors.white54),
                            border: InputBorder.none,
                          ),
                          onSubmitted: (txt) => _sendUser(txt),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send, color: Colors.purpleAccent),
                    onPressed: () => _sendUser(_controller.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionButton(String label) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.purpleAccent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: () {
        _sendUser(label);
        setState(() => _showABCButtons = false);
      },
      child: Text(label),
    );
  }
}

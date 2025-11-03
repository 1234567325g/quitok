// lib/data/ia_questions.dart
import 'dart:math';

/// Tipos de personalidad admitidos por el analizador semántico de la
/// pregunta abierta y por los mensajes adaptativos.
enum PersonaType { control, equilibrio, impulso, emocional, racional }

/// Modelo de pregunta con 3 opciones y su mapeo a valores.
/// En el flujo actual, estas opciones alimentan la parte "rápida"
/// (control / equilibrio / impulso). Los tipos extendidos se cubren
/// con la pregunta abierta (analizador semántico).
class IAQuestion {
  final String id;
  final String question;
  final String optionA;
  final String optionB;
  final String optionC;
  final String valueA; // "control" | "equilibrio" | "impulso"
  final String valueB;
  final String valueC;

  const IAQuestion({
    required this.id,
    required this.question,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.valueA,
    required this.valueB,
    required this.valueC,
  });

  /// Devuelve una copia con las opciones A/B/C barajadas,
  /// preservando su valor asociado.
  IAQuestion shuffled(Random rng) {
    final entries = <Map<String, String>>[
      {'t': optionA, 'v': valueA},
      {'t': optionB, 'v': valueB},
      {'t': optionC, 'v': valueC},
    ]..shuffle(rng);

    return IAQuestion(
      id: id,
      question: question,
      optionA: entries[0]['t']!,
      optionB: entries[1]['t']!,
      optionC: entries[2]['t']!,
      valueA: entries[0]['v']!,
      valueB: entries[1]['v']!,
      valueC: entries[2]['v']!,
    );
  }
}

/// Analiza texto libre (pregunta abierta: “¿Para qué te sirve dejar TikTok?”)
/// y devuelve un tipo de personalidad extendido + un micro-mensaje sugerido.
class OpenTextAnalyzer {
  static final _syn = _KeywordSets.build();

  /// Retorna el tipo y un micro-mensaje que puedes mostrar en el chat
  /// o guardar para personalizar notificaciones.
  static OpenAnalysis analyze(String text) {
    final t = text.toLowerCase();

    int scoreControl = 0;
    int scoreEquilibrio = 0;
    int scoreImpulso = 0;
    int scoreEmocional = 0;
    int scoreRacional = 0;

    bool anyHit = false;

    void hitControl() {
      scoreControl++;
      anyHit = true;
    }

    void hitEquilibrio() {
      scoreEquilibrio++;
      anyHit = true;
    }

    void hitImpulso() {
      scoreImpulso++;
      anyHit = true;
    }

    void hitEmocional() {
      scoreEmocional++;
      anyHit = true;
    }

    void hitRacional() {
      scoreRacional++;
      anyHit = true;
    }

    bool containsAny(Iterable<String> words) => words.any((w) => t.contains(w));

    // Proyectos / Metas → CONTROL + RACIONAL
    if (containsAny(_syn.proyecto)) {
      hitControl();
      hitRacional();
    }
    if (containsAny(_syn.meta)) {
      hitControl();
      hitRacional();
    }
    if (containsAny(_syn.trabajo)) {
      hitControl();
      hitRacional();
    }

    // Estudios / Exámenes → CONTROL + RACIONAL
    if (containsAny(_syn.estudio)) {
      hitControl();
      hitRacional();
    }
    if (containsAny(_syn.examen)) {
      hitControl();
      hitRacional();
    }

    // Tiempo / Productividad / Hábitos → EQUILIBRIO + RACIONAL
    if (containsAny(_syn.tiempo)) {
      hitEquilibrio();
      hitRacional();
    }
    if (containsAny(_syn.habito)) {
      hitEquilibrio();
      hitRacional();
    }
    if (containsAny(_syn.productividad)) {
      hitEquilibrio();
      hitRacional();
    }

    // Sueño / Salud / Descanso → EQUILIBRIO + EMOCIONAL
    if (containsAny(_syn.sueno)) {
      hitEquilibrio();
      hitEmocional();
    }
    if (containsAny(_syn.salud)) {
      hitEquilibrio();
      hitEmocional();
    }
    if (containsAny(_syn.descanso)) {
      hitEquilibrio();
      hitEmocional();
    }

    // Emociones, ansiedad, ánimo → EMOCIONAL + IMPULSO (según contexto)
    if (containsAny(_syn.ansiedad) || containsAny(_syn.estadoAnimo)) {
      hitEmocional();
    }
    if (containsAny(_syn.aburrimiento) || containsAny(_syn.impulso)) {
      hitImpulso();
    }

    // Relaciones / Familia / Amigos → EMOCIONAL + EQUILIBRIO
    if (containsAny(_syn.relaciones)) {
      hitEmocional();
      hitEquilibrio();
    }

    // Si no detectó nada, asigna equilibrio como base neutra
    if (!anyHit) scoreEquilibrio++;

    // Decide tipo dominante
    final entries = <MapEntry<PersonaType, int>>[
      MapEntry(PersonaType.control, scoreControl),
      MapEntry(PersonaType.equilibrio, scoreEquilibrio),
      MapEntry(PersonaType.impulso, scoreImpulso),
      MapEntry(PersonaType.emocional, scoreEmocional),
      MapEntry(PersonaType.racional, scoreRacional),
    ]..sort((a, b) => b.value.compareTo(a.value));

    final PersonaType top = entries.first.key;

    // Mensaje breve contextual
    final String microMessage;
    switch (top) {
      case PersonaType.control:
        microMessage =
            "Tus proyectos te esperan. Vamos a organizarlos en huecos pequeños y constantes.";
        break;
      case PersonaType.equilibrio:
        microMessage =
            "Cuidar tu tiempo y tu calma cuenta. Hagamos espacio para lo que te sienta bien.";
        break;
      case PersonaType.impulso:
        microMessage =
            "Parar a tiempo es difícil. Te ayudaré con pausas cortas y decisiones conscientes.";
        break;
      case PersonaType.emocional:
        microMessage =
            "Lo que sientes importa. Vamos a acompañar el ánimo con micro-hábitos suaves.";
        break;
      case PersonaType.racional:
        microMessage =
            "Si entiendes el porqué, es más fácil. Probemos límites claros y medibles.";
        break;
    }

    return OpenAnalysis(persona: top, message: microMessage);
  }
}

class OpenAnalysis {
  final PersonaType persona;
  final String message;
  OpenAnalysis({required this.persona, required this.message});
}

/// Diccionario simple de palabras clave (sin librerías externas).
/// Puedes ampliar sin tocar el analizador.
class _KeywordSets {
  final List<String> proyecto;
  final List<String> meta;
  final List<String> trabajo;
  final List<String> estudio;
  final List<String> examen;
  final List<String> tiempo;
  final List<String> habito;
  final List<String> productividad;
  final List<String> sueno;
  final List<String> salud;
  final List<String> descanso;
  final List<String> ansiedad;
  final List<String> estadoAnimo;
  final List<String> aburrimiento;
  final List<String> impulso;
  final List<String> relaciones;

  _KeywordSets({
    required this.proyecto,
    required this.meta,
    required this.trabajo,
    required this.estudio,
    required this.examen,
    required this.tiempo,
    required this.habito,
    required this.productividad,
    required this.sueno,
    required this.salud,
    required this.descanso,
    required this.ansiedad,
    required this.estadoAnimo,
    required this.aburrimiento,
    required this.impulso,
    required this.relaciones,
  });

  static _KeywordSets build() => _KeywordSets(
        proyecto: const [
          'proyecto',
          'proyectos',
          'objetivo',
          'objetivos',
          'meta',
          'metas',
          'avance',
          'avanzar'
        ],
        meta: const [
          'logro',
          'lograr',
          'cumplir',
          'cumplimiento',
          'resultados'
        ],
        trabajo: const ['trabajo', 'trabajar', 'tareas', 'tarea', 'productivo'],
        estudio: const [
          'estudio',
          'estudiar',
          'asignatura',
          'deberes',
          'colegio',
          'instituto',
          'universidad'
        ],
        examen: const ['examen', 'exámenes', 'prueba', 'pruebas'],
        tiempo: const [
          'tiempo',
          'organizar',
          'organización',
          'aprovechar',
          'aprovechamiento',
          'planificar',
          'planificación'
        ],
        habito: const [
          'hábito',
          'habito',
          'rutina',
          'constancia',
          'disciplina'
        ],
        productividad: const [
          'productividad',
          'eficiencia',
          'priorizar',
          'prioridades'
        ],
        sueno: const ['sueño', 'dormir', 'descansar', 'fatiga'],
        salud: const [
          'salud',
          'bienestar',
          'estrés',
          'estres',
          'dolor',
          'cansancio'
        ],
        descanso: const ['descanso', 'pausa', 'desconectar', 'desconexión'],
        ansiedad: const ['ansiedad', 'angustia', 'nervios', 'bloqueo'],
        estadoAnimo: const [
          'triste',
          'tristeza',
          'desánimo',
          'desanimo',
          'animo',
          'ánimo',
          'ánima'
        ],
        aburrimiento: const ['aburrido', 'aburrimiento', 'aburrir'],
        impulso: const [
          'impulso',
          'impulsivo',
          'ganas',
          'enganche',
          'adicción',
          'adiccion'
        ],
        relaciones: const [
          'familia',
          'amigos',
          'pareja',
          'personas',
          'gente',
          'social',
          'relación',
          'relaciones'
        ],
      );
}

/// Selecciona un lote aleatorio de N preguntas sin repetir.
/// Si N > número de preguntas, devuelve todas barajadas.
List<IAQuestion> getRandomBatch({required int n, Random? rng}) {
  rng ??= Random();
  final list = List<IAQuestion>.from(questionsList)..shuffle(rng);
  if (n >= list.length) return list;
  return list.take(n).toList();
}

/// Lista base de preguntas (reflexivas/psicológicas).
/// Mapeo actual: control / equilibrio / impulso.
/// Puedes añadir más entradas copiando y pegando el bloque IAQuestion(...).
final List<IAQuestion> questionsList = <IAQuestion>[
  IAQuestion(
    id: "Q1",
    question:
        "Cuando notas que tu atención se dispersa, ¿cómo sueles reaccionar?",
    optionA: "Rearmo el plan y continúo con lo importante.",
    optionB: "Bajo el ritmo y busco un punto medio.",
    optionC: "Me dejo llevar por algo más fácil o entretenido.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q2",
    question:
        "Si te das cuenta de que llevas demasiado con el móvil, ¿qué piensas primero?",
    optionA: "Necesito ajustarme a lo que me propuse.",
    optionB: "Quizá solo necesitaba desconectar un poco.",
    optionC: "No pasa nada, ya recuperaré luego.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q3",
    question: "Cuando te sientes bloqueado, ¿qué te ayuda a salir de ahí?",
    optionA: "Recordar el objetivo y dar un paso concreto.",
    optionB: "Hacer una pausa breve para respirar.",
    optionC: "Cambiar a algo inmediato que me entretenga.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q4",
    question:
        "¿Qué te hace volver a abrir una app de vídeos cuando no era el plan?",
    optionA: "El hábito automático.",
    optionB: "Necesito desconectar un momento.",
    optionC: "Solo un vídeo más…",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q5",
    question: "Cuando algo no sale, ¿qué te calma más?",
    optionA: "Aprender qué mejorar y seguir.",
    optionB: "Silencio o música para bajar pulsaciones.",
    optionC: "Nada, me cuesta parar la mente.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q6",
    question: "Al final del día, ¿qué te haría sentir que lo has aprovechado?",
    optionA: "Haber avanzado, aunque sea poco.",
    optionB: "Sentirme en paz y sin presión.",
    optionC: "No haberme liado con distracciones.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q7",
    question: "Cuando pasan 60 minutos sin darte cuenta, ¿qué te dices?",
    optionA: "Debo ajustar mis límites.",
    optionB: "Quizá lo necesitaba hoy.",
    optionC: "Bah, ya me pondré luego.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q8",
    question: "¿Qué te empuja más: mejorar o que se note?",
    optionA: "Mejorar de verdad.",
    optionB: "Un poco de ambas cosas.",
    optionC: "Que se note.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q9",
    question: "Si sientes que no puedes parar, ¿qué haces?",
    optionA: "Me obligo a un corte pequeño.",
    optionB: "Cambio de actividad suavemente.",
    optionC: "Sigo hasta cansarme.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q10",
    question: "Cuando te dicen que estás perdiendo el tiempo, ¿qué sientes?",
    optionA: "Tienen razón y me ajusto.",
    optionB: "Lo escucho sin agobiarme.",
    optionC: "Me pongo a la defensiva.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),

  // ---- Añade más preguntas siguiendo este patrón. Incluyo ~30 adicionales para compilar ya. ----

  IAQuestion(
    id: "Q11",
    question: "¿En qué momento del día te sientes más tú?",
    optionA: "Por la mañana, con intención clara.",
    optionB: "Depende del día; escucho mi ritmo.",
    optionC: "De noche, cuando me dejo llevar.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q12",
    question: "Cuando tu cabeza va a mil, ¿qué te centra?",
    optionA: "Reordenar prioridades con calma.",
    optionB: "Respirar y bajar el ruido.",
    optionC: "Abrir algo que me distraiga.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q13",
    question: "Si una tarea te supera, ¿cómo sueles actuar?",
    optionA: "La divido en pasos concretos.",
    optionB: "Hago pausa corta y vuelvo.",
    optionC: "La dejo y busco otra cosa.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q14",
    question: "¿Qué te haría sentir orgull@ esta semana?",
    optionA: "Cumplir lo que me proponga.",
    optionB: "Equilibrar descanso y foco.",
    optionC: "Resistir la tentación del scroll.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q15",
    question: "¿Qué temes más: no hacerlo o hacerlo mal?",
    optionA: "No hacerlo.",
    optionB: "Hacerlo mal.",
    optionC: "Ambas cosas me paran.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q16",
    question: "Cuando no sabes por dónde empezar, ¿qué haces?",
    optionA: "Elijo un primer paso claro.",
    optionB: "Espero a sentirme mejor.",
    optionC: "Me pierdo en otra cosa un rato.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q17",
    question: "¿Qué te devuelve la calma cuando te saturas?",
    optionA: "Plan mínimo y seguir.",
    optionB: "Silencio/aire/andar despacio.",
    optionC: "Vídeos o algo rápido.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q18",
    question: "¿Qué te hace perder más el control?",
    optionA: "El estrés por resultados.",
    optionB: "Interrupciones y ruido.",
    optionC: "El aburrimiento.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q19",
    question: "Cuando logras parar a tiempo, ¿qué piensas?",
    optionA: "Voy por buen camino.",
    optionB: "Así debería ser más a menudo.",
    optionC: "No sé si aguantaré la próxima.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q20",
    question: "¿Qué te conecta ahora mismo con tu mejor versión?",
    optionA: "Objetivos claros y honestos.",
    optionB: "Sentirme sereno y sin prisa.",
    optionC: "Una chispa de motivación inmediata.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),

  IAQuestion(
    id: "Q21",
    question: "Si ves a alguien muy disciplinado, ¿qué sientes?",
    optionA: "Me inspira a mejorar.",
    optionB: "Cada cual tiene su ritmo.",
    optionC: "Me frustra compararme.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q22",
    question: "¿Qué te hace avanzar cuando nadie te mira?",
    optionA: "Mi compromiso conmigo.",
    optionB: "El sentido de lo que hago.",
    optionC: "Demostrarme que puedo.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q23",
    question: "¿Qué te cansa más mentalmente?",
    optionA: "Falta de progreso real.",
    optionB: "Sobrecarga sin pausas.",
    optionC: "El tiempo sin diversión.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q24",
    question: "Cuando te equivocas varias veces, ¿qué haces?",
    optionA: "Ajusto y vuelvo a intentarlo.",
    optionB: "Me doy aire y retomo.",
    optionC: "Lo dejo por completo.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q25",
    question: "¿Qué te da energía cuando estás apagado?",
    optionA: "Algo físico/activo corto.",
    optionB: "Música o hablar con alguien.",
    optionC: "Vídeos/juegos rápidos.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q26",
    question: "¿Qué significa para ti descansar de verdad?",
    optionA: "Estar sin pantallas y sin prisa.",
    optionB: "Algo que me gusta sin presión.",
    optionC: "No pensar en nada un rato largo.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q27",
    question: "Cuando apagas TikTok a tiempo, ¿qué sientes?",
    optionA: "Orgullo y control.",
    optionB: "Normalidad, era lo lógico.",
    optionC: "Ansiedad por volver.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q28",
    question: "¿Qué te hace recuperar foco con más facilidad?",
    optionA: "Pausa técnica y lista clara.",
    optionB: "Cambiar de tarea suavemente.",
    optionC: "Música o móvil un ratito.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q29",
    question: "¿Qué te gustaría cultivar más este mes?",
    optionA: "Constancia realista.",
    optionB: "Calma y sueño reparador.",
    optionC: "Motivación para arrancar.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q30",
    question: "Cuando notas que el día se te va, ¿qué piensas?",
    optionA: "Mañana ajusto tiempos.",
    optionB: "Hoy estuvo bien así.",
    optionC: "Siempre me pasa lo mismo.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),

  IAQuestion(
    id: "Q31",
    question: "¿Qué te ayuda a dormir con la mente tranquila?",
    optionA: "Escribir y plan breve.",
    optionB: "Música o silencio total.",
    optionC: "Caer rendido del todo.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q32",
    question: "Cuando te comparas con alguien mejor, ¿qué haces?",
    optionA: "Lo uso para aprender.",
    optionB: "Intento soltarlo.",
    optionC: "Me desanimo fácil.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q33",
    question: "¿Qué te mueve más ahora mismo?",
    optionA: "Crecer paso a paso.",
    optionB: "Cuidar tu bienestar.",
    optionC: "Escapar del aburrimiento.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q34",
    question: "Cuando resistes una tentación, ¿qué sientes?",
    optionA: "Fuerza real.",
    optionB: "Alivio y calma.",
    optionC: "Ganas de volver luego.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q35",
    question: "¿Qué te gustaría ganar si equilibras el móvil?",
    optionA: "Más tiempo útil.",
    optionB: "Más paz mental.",
    optionC: "Más ganas y energía.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q36",
    question: "Cuando estás en silencio, ¿qué te ocurre?",
    optionA: "Escucho mis ideas.",
    optionB: "Me relaja bastante.",
    optionC: "Me incomoda y busco ruido.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q37",
    question: "Si tuvieras una hora solo para ti, ¿qué elegirías?",
    optionA: "Algo activo/creative útil.",
    optionB: "Música/charlar/pensar.",
    optionC: "Móvil y desconectar total.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q38",
    question: "Cuando te quedas sin motivación, ¿qué haces?",
    optionA: "Sigo con un micro-paso.",
    optionB: "Descanso/pausa consciente.",
    optionC: "Lo dejo para mañana.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q39",
    question: "¿Qué te hace sentir presente de verdad?",
    optionA: "Respirar y notar el cuerpo.",
    optionB: "Hacer algo con las manos.",
    optionC: "Apagar el móvil un rato.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
  IAQuestion(
    id: "Q40",
    question: "¿Qué te frena con más frecuencia?",
    optionA: "Exigirme más de la cuenta.",
    optionB: "No escuchar mis límites.",
    optionC: "La rutina de distracción.",
    valueA: "control",
    valueB: "equilibrio",
    valueC: "impulso",
  ),
];

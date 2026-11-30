import 'models.dart';

const demoHour = 3600000;

class DemoPetCompletion {
  const DemoPetCompletion({
    required this.id,
    required this.color,
    required this.size,
    required this.sex,
    required this.age,
    required this.collar,
    required this.eventHoursAgo,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String color;
  final String size;
  final String sex;
  final String age;
  final String collar;
  final int eventHoursAgo;
  final double latitude;
  final double longitude;
}

class DemoSightingEntry {
  const DemoSightingEntry({required this.petId, required this.sighting});

  final String petId;
  final PetSighting sighting;
}

class DemoContent {
  static const version = 3;

  static Pet presentationPet(int now) => Pet(
    id: 'demo-pingo-rua-da-areia',
    ownerId: 'u-demo',
    name: 'Pingo',
    species: 'Jabuti',
    breed: 'Jabuti-piranga',
    description:
        'Anúncio demonstrativo. Pingo é um jabuti de casco escuro, '
        'com manchas claras e marcas alaranjadas na cabeça e nas patas. '
        'Último local visto: Rua da Areia, no Centro de João Pessoa.',
    city: 'João Pessoa/PB — Centro',
    lastSeen: 'Rua da Areia, Centro',
    phone: '',
    photo: 'assets/demo/pets/pingo-jabuti.png',
    status: PetStatus.lost,
    time: now,
    color: 'Casco escuro, manchas claras e marcas alaranjadas',
    size: 'Médio',
    sex: 'Não informado',
    age: 'Não informada',
    collar: 'Sem identificação',
    latitude: -7.1154511,
    longitude: -34.8871166,
  );

  static List<PetPost> presentationGallery(int now) => [
    PetPost(
      id: 'demo-galeria-pingo',
      authorId: 'u-demo',
      text: 'Pingo — jabuti de casco escuro, com manchas claras e marcas alaranjadas.',
      photo: 'assets/demo/pets/pingo-jabuti.png',
      isPetGallery: true,
      time: now,
    ),
    PetPost(
      id: 'demo-galeria-nuvem',
      authorId: 'u-demo',
      text: 'Nuvem — cão pequeno de pelo branco curto, com orelhas grandes e eretas.',
      photo: 'assets/demo/pets/nuvem-cachorro.png',
      isPetGallery: true,
      time: now + 1,
    ),
    PetPost(
      id: 'demo-galeria-damasco',
      authorId: 'u-demo',
      text: 'Damasco — gato branco e laranja, de olhos dourados e coleira rosa com guizo.',
      photo: 'assets/demo/pets/damasco-gato.png',
      isPetGallery: true,
      time: now + 2,
    ),
  ];

  static List<Pet> additionalPets(int now) => [
    Pet(
      id: 'demo-p5',
      ownerId: 'u-projeto',
      name: 'Luna',
      species: 'Gato',
      breed: 'Sem raça definida',
      description: 'História fictícia: gatinha encontrada na Praça da Paz. Está em segurança com voluntários demonstrativos.',
      city: 'João Pessoa/PB',
      lastSeen: 'Praça da Paz, Bancários',
      phone: '',
      status: PetStatus.found,
      time: now - 2 * demoHour,
      latitude: -7.147651,
      longitude: -34.843542,
      photo: 'assets/demo/pets/siames-encontrado.png',
    ),
    Pet(
      id: 'demo-p6',
      ownerId: 'u-demo',
      name: 'PRETA',
      species: 'Cachorro',
      breed: 'Sem raça definida',
      description:
          'Cachorra preta desaparecida durante passeio,usava coleira vermelha.',
      city: 'João Pessoa/PB',
      lastSeen: 'Região do Altiplano Cabo Branco',
      phone: '',
      status: PetStatus.lost,
      time: now - 8 * demoHour,
      latitude: -7.135,
      longitude: -34.829,
      photo: 'assets/demo/pets/bento.jpg',
    ),
    Pet(
      id: 'demo-p7',
      ownerId: 'u-demo',
      name: 'Tobby',
      species: 'Gato',
      breed: 'Sem raça definida',
      description: 'Gato preto e branco, com olhos de cores diferentes. Localização não informada.',
      city: 'Não informada',
      lastSeen: 'Localização não informada',
      phone: '',
      status: PetStatus.lost,
      time: now,
      photo: 'assets/demo/pets/tobby.jpg',
    ),
  ];

  static const userPhotos = <String, String>{
    'u-demo': 'assets/demo/community/anca_clara.jpg',
    'u-carlos': 'assets/demo/community/dr_dolittle.png',
    'u-marina': 'assets/demo/community/marina.png',
    'u-educador': 'assets/demo/community/rafael_monteiro.png',
    'u-juliana': 'assets/demo/community/juliana_rocha.jpg',
    'u-rafael': 'assets/demo/community/rafael_mendes.jpg',
  };

  static const petPhotos = <String, String>{
    'p1': 'assets/demo/pets/thor.png',
    'p2': 'assets/demo/pets/gato_sphynx.png',
    'p3': 'assets/demo/pets/mel.png',
    'p4': 'assets/demo/pets/piu.png',
  };

  static const petCompletions = <DemoPetCompletion>[
    DemoPetCompletion(
      id: 'p1',
      color: 'Dourado',
      size: 'Grande',
      sex: 'Macho',
      age: '4 anos',
      collar: 'Coleira azul com plaquinha redonda',
      eventHoursAgo: 7,
      latitude: -7.147651,
      longitude: -34.843542,
    ),
    DemoPetCompletion(
      id: 'p2',
      color: 'Rosa claro, sem pelos',
      size: 'Médio',
      sex: 'Macho',
      age: 'Aproximadamente 3 anos',
      collar: 'Sem coleira',
      eventHoursAgo: 28,
      latitude: -7.115,
      longitude: -34.826,
    ),
    DemoPetCompletion(
      id: 'p3',
      color: 'Caramelo com peito branco',
      size: 'Pequeno',
      sex: 'Fêmea',
      age: '2 anos',
      collar: 'Coleira vermelha',
      eventHoursAgo: 52,
      latitude: -7.175,
      longitude: -34.833,
    ),
    DemoPetCompletion(
      id: 'p4',
      color: 'Cinza, amarelo e laranja',
      size: 'Pequeno',
      sex: 'Macho',
      age: '1 ano',
      collar: 'Sem identificação',
      eventHoursAgo: 94,
      latitude: -7.067,
      longitude: -34.843,
    ),
  ];

  static List<PetUser> initialUsers() => [
    PetUser(
      id: 'u-demo',
      name: 'Ana Clara',
      email: 'demo@buscapet.com',
      password: '123456',
      city: 'João Pessoa/PB',
      bio: 'Tutora do Thor e da Mel. Ajudo a divulgar pets perdidos!',
    ),
    PetUser(
      id: 'u-carlos',
      name: 'Dr. Dolittle',
      email: 'carlos@buscapet.com',
      password: '123456',
      city: 'João Pessoa/PB',
      bio: 'Voluntário em abrigo de animais.',
    ),
    PetUser(
      id: 'u-marina',
      name: 'Marina Lima',
      email: 'marina@buscapet.com',
      password: '123456',
      city: 'João Pessoa/PB',
      bio: 'Amo gatos.',
    ),
  ];

  static List<PetUser> additionalUsers() => [
    PetUser(
      id: 'u-vet-camila',
      name: 'Camila Nogueira • Profissional fictícia',
      email: 'camila@example.invalid',
      password: '123456',
      city: 'João Pessoa/PB',
      bio: 'Veterinária fictícia. Perfil demonstrativo, sem registro profissional real.',
      photo: 'assets/demo/community/veterinaria.png',
    ),
    PetUser(
      id: 'u-educador',
      name: 'Rafael Monteiro • Profissional fictício',
      email: 'rafael@example.invalid',
      password: '123456',
      city: 'João Pessoa/PB',
      bio: 'Educador canino fictício. Conteúdo demonstrativo.',
    ),
    PetUser(
      id: 'u-projeto',
      name: 'Patas de Jampa • Projeto fictício',
      email: 'patas@example.invalid',
      password: '123456',
      city: 'João Pessoa/PB',
      bio: 'Projeto demonstrativo de adoção e lar temporário. Não representa uma instituição real.',
      photo: 'assets/demo/community/protetores.png',
    ),
    PetUser(
      id: 'u-juliana',
      name: 'Juliana Rocha',
      email: 'juliana@buscapet.com',
      password: '123456',
      city: 'João Pessoa/PB',
      bio: 'Protetora independente e tutora de dois gatos.',
      photo: 'assets/demo/community/juliana_rocha.jpg',
    ),
    PetUser(
      id: 'u-rafael',
      name: 'Rafael Mendes',
      email: 'rafael@buscapet.com',
      password: '123456',
      city: 'João Pessoa/PB',
      bio: 'Fotógrafo e voluntário em buscas de animais perdidos.',
      photo: 'assets/demo/community/rafael_mendes.jpg',
    ),
  ];

  static List<Pet> initialPets(int now) => [
    Pet(
      id: 'p1',
      ownerId: 'u-demo',
      name: 'Thor',
      species: 'Cachorro',
      breed: 'Golden Retriever',
      description:
          'Muito dócil, usa coleira azul com plaquinha. Atende pelo nome.',
      city: 'João Pessoa/PB',
      lastSeen: 'Praça da Paz, no bairro dos Bancários',
      phone: '(83) 0000-0001',
      status: PetStatus.lost,
      time: now - 5 * demoHour,
    ),
    Pet(
      id: 'p2',
      ownerId: 'u-carlos',
      name: 'Sem nome',
      species: 'Gato',
      breed: 'Sphynx',
      description: 'Gato sem pelos, com pele rosada e enrugada, orelhas grandes e olhos claros. Encontrado próximo à orla, muito manso e aparenta estar bem cuidado.',
      city: 'João Pessoa/PB',
      lastSeen: 'Orla de Tambaú, próximo ao calçadão',
      phone: '(83) 0000-0002',
      status: PetStatus.found,
      time: now - 26 * demoHour,
      photo: 'assets/demo/pets/gato_sphynx.png',
    ),
    Pet(
      id: 'p3',
      ownerId: 'u-marina',
      name: 'Mel',
      species: 'Cachorro',
      breed: 'Vira-lata caramelo',
      description: 'Pequena, orelhas caídas, tem uma mancha branca no peito.',
      city: 'João Pessoa/PB',
      lastSeen: 'Mangabeira, próximo a uma praça pública',
      phone: '(83) 0000-0003',
      status: PetStatus.lost,
      time: now - 50 * demoHour,
    ),
    Pet(
      id: 'p4',
      ownerId: 'u-demo',
      name: 'Piu',
      species: 'Ave',
      breed: 'Calopsita',
      description: 'Calopsita cinza com bochechas laranja. Foi reencontrada com ajuda da comunidade.',
      city: 'João Pessoa/PB',
      lastSeen: 'Bessa, próximo a uma área pública arborizada',
      phone: '(83) 0000-0001',
      status: PetStatus.found,
      time: now - 90 * demoHour,
    ),
  ];

  static List<DemoSightingEntry> sightings(int now) => [
    DemoSightingEntry(
      petId: 'p1',
      sighting: PetSighting(
        id: 'avistamento-p1-1',
        authorId: 'u-carlos',
        location: 'Praça da Paz, entrada próxima aos Bancários',
        note: 'Vi um Golden com coleira azul no fim da tarde.',
        time: now - 5 * demoHour,
        latitude: -7.1474,
        longitude: -34.8432,
      ),
    ),
    DemoSightingEntry(
      petId: 'p1',
      sighting: PetSighting(
        id: 'avistamento-p1-2',
        authorId: 'u-juliana',
        location: 'Bancários, próximo à Praça da Paz',
        note:
            'Um cachorro parecido seguia em direção à praça, sem acompanhante.',
        time: now - 3 * demoHour,
        latitude: -7.1468,
        longitude: -34.8428,
      ),
    ),
    DemoSightingEntry(
      petId: 'p3',
      sighting: PetSighting(
        id: 'avistamento-p3-1',
        authorId: 'u-rafael',
        location: 'Mangabeira, próximo a uma praça pública',
        note: 'Uma cadelinha caramelo foi vista atravessando a avenida com cuidado.',
        time: now - 21 * demoHour,
        latitude: -7.175,
        longitude: -34.833,
      ),
    ),
  ];

  static List<PetPost> initialPosts(int now) => [
    PetPost(
      id: 's1',
      authorId: 'u-carlos',
      text: 'Bom dia, pessoal! Hoje fizemos um mutirão demonstrativo de divulgação em Mangabeira. Obrigado a todos que ajudaram. Juntos encontramos mais pets! 🐾',
      time: now - 3 * demoHour,
      likes: ['u-demo', 'u-marina'],
      comments: [
        PetComment(
          id: 'c1',
          authorId: 'u-marina',
          text: 'Parabéns pela iniciativa!',
          time: now - 2 * demoHour,
        ),
      ],
    ),
    PetPost(
      id: 's2',
      authorId: 'u-marina',
      text: 'Dica: mantenha sempre a foto atualizada do seu pet e o microchip em dia. Facilita muito a busca. 🐶🐱',
      time: now - 30 * demoHour,
      likes: ['u-carlos'],
    ),
  ];

  static List<PetPost> additionalPosts(int now) => [
    PetPost(
      id: 'demo-prevencao-v3',
      authorId: 'u-vet-camila',
      photo: 'assets/demo/community/veterinaria.png',
      time: now,
      text: 'CUIDADOS • Prevenção em cada fase\nLeve a carteira de vacinação e conte ao veterinário sobre alimentação, rotina e mudanças de comportamento. O plano preventivo deve considerar idade, saúde e estilo de vida.\n\nReferência: WSAVA — wsava.org/Global-Guidelines/Vaccination-Guidelines/\nConteúdo educativo. Procure um médico-veterinário para orientação individual.',
    ),
    PetPost(
      id: 'demo-identificacao-v3',
      authorId: 'u-vet-camila',
      photo: 'assets/demo/pets/thor.png',
      time: now - demoHour,
      text: 'CUIDADOS • Identificação que acompanha o animal\nA plaquinha e o microchip são complementares. Mantenha os contatos do cadastro atualizados; o microchip não é um rastreador GPS.\n\nReferência: AVMA — avma.org/microchipping-animals-faq\nConteúdo educativo. Consulte um médico-veterinário.',
    ),
    PetPost(
      id: 'demo-castracao-v3',
      authorId: 'u-vet-camila',
      photo: 'assets/demo/community/veterinaria.png',
      time: now - 2 * demoHour,
      text: 'CUIDADOS • Conversando sobre castração\nA castração ajuda a evitar ninhadas não planejadas. Converse com o veterinário sobre benefícios, riscos e momento adequado para o seu animal. Não existe uma indicação única para todos os pacientes.\n\nReferência: AVMA — avma.org/resources-tools/pet-owners/petcare/spaying-and-neutering\nConteúdo educativo, sem prescrição.',
    ),
    PetPost(
      id: 'demo-cuidados-1',
      authorId: 'u-educador',
      text: 'CUIDADOS • Conteúdo educativo do protótipo\nMantenha água fresca disponível e planeje passeios nos horários mais frescos. Em caso de dúvidas sobre a saúde do animal, procure um médico-veterinário.',
      time: now - demoHour,
      comments: [
        PetComment(
          id: 'demo-cuidado-c1',
          authorId: 'u-demo',
          text: 'Vou levar água nos passeios pela região dos Bancários.',
          time: now,
        ),
      ],
    ),
    PetPost(
      id: 'demo-cuidados-2',
      authorId: 'u-educador',
      text: 'PASSEIO SEGURO • Conteúdo demonstrativo\nConfira o ajuste da coleira e utilize guia durante os passeios na orla de Cabo Branco. Reserve tempo para o animal explorar com calma.',
      photo: 'assets/demo/community/passeio_seguro.png',
      time: now - 2 * demoHour,
    ),
    PetPost(
      id: 'demo-adocao',
      authorId: 'u-projeto',
      text: 'ADOÇÃO RESPONSÁVEL • História fictícia\nLuna, uma gatinha adulta resgatada na região de Manaíra, procura uma família nesta demonstração. Antes de adotar, avalie tempo, despesas e o compromisso de cuidar por toda a vida.',
      photo: 'assets/demo/pets/siames-encontrado.png',
      time: now - 3 * demoHour,
      comments: [
        PetComment(
          id: 'demo-adocao-c1',
          authorId: 'u-marina',
          text: 'A adoção de animais adultos também merece atenção!',
          time: now - demoHour,
        ),
      ],
    ),
    PetPost(
      id: 'demo-campanha',
      authorId: 'u-projeto',
      text: 'CAMPANHA DEMONSTRATIVA • Evento fictício\nExemplo de arrecadação de ração para lares temporários de Mangabeira e Valentina de Figueiredo. Esta campanha não recebe doações e não representa uma ação real.',
      time: now - 4 * demoHour,
    ),
    PetPost(
      id: 'demo-novidades',
      authorId: 'u-carlos',
      text: 'NOVIDADES DA CAUSA ANIMAL • Conteúdo do protótipo\nProjeto fictício apresenta uma ação educativa sobre identificação de animais no Altiplano e no Bessa. A história foi criada exclusivamente para demonstração.',
      time: now - 5 * demoHour,
    ),
    PetPost(
      id: 'demo-encontro',
      authorId: 'u-juliana',
      text: 'ENCONTRADO • História fictícia\nPiu foi encontrado no Bessa. A comunidade ajudou compartilhando a foto e registrando informações.',
      photo: 'assets/demo/pets/piu.png',
      time: now - 6 * demoHour,
    ),
    PetPost(
      id: 's3',
      authorId: 'u-juliana',
      text: 'Animal achado na orla de Tambaú: encontrei este gatinho siamês próximo ao calçadão. Ele está seguro, tomou água e parece acostumado com pessoas. Alguém reconhece?',
      photo: 'assets/demo/pets/siames-encontrado.png',
      time: now - 7 * demoHour,
      likes: ['u-demo', 'u-carlos', 'u-marina'],
      comments: [
        PetComment(
          id: 'c-s3-1',
          authorId: 'u-demo',
          text: 'Vou compartilhar no grupo do bairro agora.',
          time: now - 6 * demoHour,
        ),
        PetComment(
          id: 'c-s3-2',
          authorId: 'u-rafael',
          text:
              'A coleira não aparece na foto. Você verificou se tem microchip?',
          time: now - 5 * demoHour,
        ),
      ],
    ),
    PetPost(
      id: 's4',
      authorId: 'u-demo',
      text: 'Seguimos procurando o Thor. Ele usa coleira azul e foi visto pela última vez na Praça da Paz, nos Bancários. Qualquer informação ajuda muito.',
      photo: 'assets/demo/pets/thor.png',
      time: now - 4 * demoHour,
      likes: ['u-carlos', 'u-marina', 'u-juliana', 'u-rafael'],
      comments: [
        PetComment(
          id: 'c-s4-1',
          authorId: 'u-juliana',
          text: 'Vi um cachorro parecido perto da Praça da Paz hoje cedo. Registrei o ponto aproximado no mapa.',
          time: now - 3 * demoHour,
        ),
        PetComment(
          id: 'c-s4-2',
          authorId: 'u-carlos',
          text: 'Estou na região e vou ajudar a procurar no fim da tarde.',
          time: now - 2 * demoHour,
        ),
      ],
    ),
    PetPost(
      id: 's5',
      authorId: 'u-rafael',
      text: 'A Mel ainda está desaparecida em Mangabeira. Ela é pequena, tem uma mancha branca no peito e costuma se aproximar quando chamam com calma.',
      photo: 'assets/demo/pets/mel.png',
      time: now - 11 * demoHour,
      likes: ['u-demo', 'u-marina'],
      comments: [
        PetComment(
          id: 'c-s5-1',
          authorId: 'u-marina',
          text:
              'Compartilhei com os moradores próximos às praças de Mangabeira.',
          time: now - 9 * demoHour,
        ),
      ],
    ),
  ];
}

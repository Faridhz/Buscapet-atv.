import 'package:flutter/material.dart';

Widget _communityPhoto(String path, {double maxHeight = 280}) => ClipRRect(
  borderRadius: BorderRadius.circular(24),
  child: LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth.isFinite ? constraints.maxWidth : 600)
          .toDouble();
      final height = (width / (16 / 9)).clamp(0.0, maxHeight).toDouble();
      return ColoredBox(
        color: const Color(0xFFF7F1EB),
        child: SizedBox(
          width: width,
          height: height,
          child: Image.asset(
            path,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                const Center(child: Icon(Icons.person_outline, size: 70)),
          ),
        ),
      );
    },
  ),
);

class CommunityProfile {
  const CommunityProfile(
    this.name,
    this.role,
    this.description,
    this.region,
    this.image,
  );
  final String name, role, description, region, image;
}

const communityProfiles = <String, CommunityProfile>{
  'u-vet-camila': CommunityProfile(
    'Camila Nogueira',
    'Medicina veterinária • prevenção e bem-estar',
    'Compartilho orientações para ajudar tutores a preparar consultas e construir uma rotina de cuidados. O acompanhamento deve ser individualizado por um médico-veterinário.',
    'João Pessoa • Bancários e Tambaú',
    'assets/demo/community/veterinaria.png',
  ),
  'u-educador': CommunityProfile(
    'Rafael Monteiro',
    'Educação canina • convivência e passeios',
    'Conteúdo sobre enriquecimento ambiental, passeios e adaptação. Respeito ao ritmo de cada animal e orientação responsável para as famílias.',
    'João Pessoa • Cabo Branco e Altiplano',
    'assets/demo/community/rafael_monteiro.png',
  ),
  'u-juliana': CommunityProfile(
    'Juliana Rocha',
    'Proteção animal • lares temporários',
    'Organização comunitária, divulgação de animais e apoio à adoção responsável. Responsável pela ação demonstrativa de castração em Mangabeira.',
    'Mangabeira • Valentina • Bancários',
    'assets/demo/community/juliana_rocha.jpg',
  ),
  'u-projeto': CommunityProfile(
    'Patas de Jampa',
    'Grupo de proteção animal',
    'Rede demonstrativa de apoio a protetores e lares temporários. Organização: Juliana Rocha. Atuação em adoção responsável, orientação e planejamento de ações de castração.',
    'Mangabeira • Valentina de Figueiredo',
    'assets/demo/community/protetores.png',
  ),
};

class CommunityProfilePage extends StatelessWidget {
  const CommunityProfilePage({super.key, required this.profile});
  final CommunityProfile profile;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Conheça quem participa')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _communityPhoto(profile.image),
        const SizedBox(height: 20),
        Text(profile.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          profile.role,
          style: const TextStyle(
            color: Color(0xFF1F7A8C),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Perfil demonstrativo',
          style: TextStyle(color: Colors.black54),
        ),
        const Divider(height: 32),
        Text(
          profile.description,
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 20),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.location_on_outlined),
          title: Text(profile.region),
        ),
        const Text(
          'Personagens e ações fictícios. Nenhuma consulta, inscrição ou doação é recebida por este perfil.',
          style: TextStyle(color: Colors.black54),
        ),
      ],
    ),
  );
}

class CampaignDetailsPage extends StatelessWidget {
  const CampaignDetailsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ação de castração')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _communityPhoto('assets/demo/community/protetores.png', maxHeight: 260),
        const SizedBox(height: 20),
        Text(
          'Cuidar começa com planejamento',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text('Mangabeira e Valentina • João Pessoa/PB'),
        const SizedBox(height: 12),
        const Chip(label: Text('Campanha demonstrativa')),
        const Text(
          'Organização: Juliana Rocha • Patas de Jampa\n\nObjetivo ilustrativo: planejar o atendimento de 30 animais com avaliação veterinária individual. O local seria um espaço público autorizado em Mangabeira; nenhum atendimento está agendado.',
        ),
        const SizedBox(height: 20),
        const Text('Andamento ilustrativo: 12 de 30 cadastros'),
        const SizedBox(height: 8),
        const LinearProgressIndicator(value: .4, minHeight: 8),
        const SizedBox(height: 20),
        ...[
          '1. Mobilização da comunidade — exemplo concluído',
          '2. Inscrições e triagem — etapa ilustrativa atual',
          '3. Avaliação e agendamento veterinário — planejado',
          '4. Procedimento e acompanhamento — planejado',
        ].map(
          (text) => ListTile(
            leading: const Icon(Icons.checklist_outlined),
            title: Text(text),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'A indicação, o momento e os cuidados da castração dependem de avaliação veterinária. Não há inscrições, pagamentos, vagas ou parceiros reais nesta demonstração.',
        ),
      ],
    ),
  );
}

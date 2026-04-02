// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appName => 'Alepha';

  @override
  String get login_welcome => 'Bem-vindo de volta';

  @override
  String get login_subtitle => 'Faca login para continuar estudando.';

  @override
  String get login_email => 'Email';

  @override
  String get login_emailHint => 'seu@email.com';

  @override
  String get login_emailError => 'Insira um email valido';

  @override
  String get login_password => 'Senha';

  @override
  String get login_passwordHint => '••••••••';

  @override
  String get login_passwordError => 'A senha deve ter pelo menos 6 caracteres';

  @override
  String get login_submit => 'Entrar';

  @override
  String get login_orContinueWith => 'ou continue com';

  @override
  String get login_noAccount => 'Nao tem uma conta? Cadastre-se';

  @override
  String get register_title => 'Crie sua conta';

  @override
  String get register_subtitle =>
      'Comece a transformar suas aulas em conhecimento.';

  @override
  String get register_fullName => 'Nome completo';

  @override
  String get register_fullNameHint => 'Seu nome';

  @override
  String get register_fullNameEmpty => 'Insira seu nome';

  @override
  String get register_fullNameShort => 'Nome deve ter pelo menos 2 caracteres';

  @override
  String get register_emailError => 'Insira um email valido';

  @override
  String get register_emailFormat => 'Formato de email invalido';

  @override
  String get register_passwordHint => 'Minimo 8 caracteres';

  @override
  String get register_passwordEmpty => 'Insira uma senha';

  @override
  String get register_passwordShort =>
      'A senha deve ter pelo menos 8 caracteres';

  @override
  String get register_passwordUppercase =>
      'A senha deve conter pelo menos uma letra maiuscula';

  @override
  String get register_passwordNumber =>
      'A senha deve conter pelo menos um numero';

  @override
  String get register_confirmPassword => 'Confirmar senha';

  @override
  String get register_confirmPasswordHint => 'Repita a senha';

  @override
  String get register_confirmPasswordEmpty => 'Confirme sua senha';

  @override
  String get register_confirmPasswordMismatch => 'As senhas nao coincidem';

  @override
  String get register_submit => 'Criar conta';

  @override
  String get register_success => 'Conta criada com sucesso! Faca login.';

  @override
  String get register_hasAccount => 'Ja tem uma conta? Faca login';

  @override
  String get home_title => 'Minhas Aulas';

  @override
  String get home_loadError => 'Erro ao carregar sessoes';

  @override
  String get home_retry => 'Tentar novamente';

  @override
  String get home_empty => 'Nenhuma aula gravada ainda';

  @override
  String get home_emptyHint => 'Toque no botao + para gravar sua primeira aula';

  @override
  String get home_untitled => 'Sessao sem titulo';

  @override
  String get home_deleteTitle => 'Deletar sessao';

  @override
  String home_deleteConfirm(String title) {
    return 'Tem certeza que deseja deletar \"$title\"? Esta acao nao pode ser desfeita.';
  }

  @override
  String get home_cancel => 'Cancelar';

  @override
  String get home_delete => 'Deletar';

  @override
  String get home_deleted => 'Sessao deletada';

  @override
  String home_deleteError(String error) {
    return 'Erro ao deletar: $error';
  }

  @override
  String get home_open => 'Abrir';

  @override
  String get home_processingError => 'Erro no processamento';

  @override
  String get home_chatGlobal => 'Chat Global';

  @override
  String get nav_home => 'Inicio';

  @override
  String get nav_record => 'Gravar';

  @override
  String get nav_plans => 'Planos';

  @override
  String get nav_profile => 'Perfil';

  @override
  String get profile_title => 'Perfil';

  @override
  String get profile_userFallback => 'Usuario';

  @override
  String get profile_appearance => 'Aparencia';

  @override
  String get profile_themeDark => 'Tema escuro';

  @override
  String get profile_themeLight => 'Tema claro';

  @override
  String get profile_managePlan => 'Gerenciar Plano';

  @override
  String get profile_managePlanSub => 'Veja e altere sua assinatura';

  @override
  String get profile_notifications => 'Notificacoes';

  @override
  String get profile_notificationsSub => 'Em breve';

  @override
  String get profile_notificationsComingSoon =>
      'Configuracao de notificacoes estara disponivel em breve.';

  @override
  String get profile_storage => 'Armazenamento';

  @override
  String get profile_storageSub => 'Cache e dados offline';

  @override
  String get profile_help => 'Ajuda e Suporte';

  @override
  String get profile_helpSub => 'FAQ, contato e feedback';

  @override
  String get profile_about => 'Sobre';

  @override
  String get profile_aboutVersion => 'Alepha v1.0.0';

  @override
  String get profile_logout => 'Sair';

  @override
  String get storage_title => 'Armazenamento';

  @override
  String get storage_cacheLabel => 'Cache e arquivos temporarios';

  @override
  String get storage_calculating => 'Calculando...';

  @override
  String get storage_info =>
      'Limpar o cache remove arquivos temporarios e chunks de audio nao enviados. Seus dados de aulas processadas nao serao afetados.';

  @override
  String get storage_clearButton => 'Limpar Cache';

  @override
  String get storage_clearing => 'Limpando...';

  @override
  String get storage_clearSuccess => 'Cache limpo com sucesso';

  @override
  String storage_clearError(String error) {
    return 'Erro ao limpar cache: $error';
  }

  @override
  String get help_title => 'Ajuda e Suporte';

  @override
  String get help_needHelp => 'Precisa de ajuda?';

  @override
  String get help_contactUs => 'Entre em contato com nosso suporte';

  @override
  String get help_email => 'Email';

  @override
  String get help_whatsapp => 'WhatsApp';

  @override
  String get help_emailError => 'Nao foi possivel abrir o email';

  @override
  String get help_whatsappError => 'Nao foi possivel abrir o WhatsApp';

  @override
  String get help_faqTitle => 'PERGUNTAS FREQUENTES';

  @override
  String get faq_q1 => 'Como gravar uma aula?';

  @override
  String get faq_a1 =>
      'Na tela inicial, toque no botao de microfone (+). Conceda permissao de microfone quando solicitado e a gravacao iniciara automaticamente. O audio e dividido em pedacos de 30 segundos para envio seguro.';

  @override
  String get faq_q2 => 'Quanto tempo leva o processamento?';

  @override
  String get faq_a2 =>
      'Dependendo da duracao da aula, o processamento pode levar de 2 a 10 minutos. Voce recebera uma notificacao quando estiver pronto. O progresso pode ser acompanhado na tela inicial.';

  @override
  String get faq_q3 => 'Posso organizar minhas aulas em pastas?';

  @override
  String get faq_a3 =>
      'Sim! Abra o menu lateral (drawer) e crie diretorios. Voce pode criar sub-diretorios e organizar suas aulas hierarquicamente. Cada diretorio tambem possui seu proprio chat IA.';

  @override
  String get faq_q4 => 'Como funciona o chat IA?';

  @override
  String get faq_a4 =>
      'O Alepha usa IA (RAG) para responder perguntas baseadas no conteudo das suas aulas. Voce pode perguntar sobre uma aula especifica (aba Chat no material), sobre um diretorio, ou fazer perguntas globais usando o Chat Global.';

  @override
  String get faq_q5 => 'Meus dados estao seguros?';

  @override
  String get faq_a5 =>
      'Sim. Seus audios sao armazenados em servidores seguros (Google Cloud Storage) e transmitidos via HTTPS. Seus dados sao privados e nao sao compartilhados.';

  @override
  String get faq_q6 => 'Como exportar flashcards para o Anki?';

  @override
  String get faq_a6 =>
      'Apos o processamento da aula, acesse o material de estudo. Os flashcards gerados podem ser exportados no formato .apkg, compativel com o Anki.';

  @override
  String get about_version => 'Versao 1.0.0 (build 1)';

  @override
  String get about_description =>
      'Transforme suas aulas em materiais de estudo com inteligencia artificial. Grave, transcreva, resuma e estude com flashcards, mapas mentais e chat IA.';

  @override
  String get about_terms => 'Termos de Uso';

  @override
  String get about_privacy => 'Politica de Privacidade';

  @override
  String get about_licenses => 'Licencas de Codigo Aberto';

  @override
  String get about_copyright =>
      '2024-2026 Alepha. Todos os direitos reservados.';

  @override
  String get onboarding_skip => 'Pular';

  @override
  String get onboarding_next => 'Proximo';

  @override
  String get onboarding_start => 'Comecar';

  @override
  String get onboarding_title1 => 'Grave suas aulas';

  @override
  String get onboarding_desc1 =>
      'Aperte gravar e pronto. O Alepha captura o audio da sua aula e envia automaticamente para processamento.';

  @override
  String get onboarding_title2 => 'IA faz o trabalho pesado';

  @override
  String get onboarding_desc2 =>
      'Transcricao, resumo, flashcards, mapa mental e pontos-chave — tudo gerado automaticamente pela inteligencia artificial.';

  @override
  String get onboarding_title3 => 'Estude de verdade';

  @override
  String get onboarding_desc3 =>
      'Revise com flashcards, tire duvidas no chat IA e organize suas materias em pastas. Tudo num so lugar.';

  @override
  String get connectivity_offline => 'Sem conexao com a internet';

  @override
  String get connectivity_check => 'Verificar';

  @override
  String get recording_title => 'Gravar Aula';

  @override
  String get recording_micPermission =>
      'Permissao de microfone necessaria para gravar';

  @override
  String get recording_webNotAvailable =>
      'Gravacao nao disponivel no navegador. Anexe um arquivo de audio.';

  @override
  String recording_startError(String error) {
    return 'Erro ao iniciar gravacao: $error';
  }

  @override
  String get recording_fileAccessError =>
      'Nao foi possivel acessar o arquivo selecionado';

  @override
  String get recording_fileTooLarge => 'Arquivo muito grande. Maximo: 500 MB';

  @override
  String get recording_fileReadError =>
      'Nao foi possivel ler o arquivo no navegador';

  @override
  String recording_fileError(String error) {
    return 'Erro ao selecionar arquivo: $error';
  }

  @override
  String get recording_uploadSuccess =>
      'Arquivo enviado! Processamento iniciado.';

  @override
  String get recording_recordSuccess => 'Aula enviada! Processamento iniciado.';

  @override
  String recording_uploadError(String error) {
    return 'Erro no upload: $error';
  }

  @override
  String get recording_submit => 'Enviar para processamento';

  @override
  String get recording_removeFile => 'Remover arquivo';

  @override
  String get recording_attachAudio => 'Ou anexe um arquivo de audio';

  @override
  String get recording_attachAudioShort => 'Anexar arquivo de audio';

  @override
  String get recording_noDirectories =>
      'Nenhum diretorio criado. Crie um no menu lateral.';

  @override
  String get recording_chooseDirectory => 'Escolher Diretorio';

  @override
  String get recording_noDirectory => 'Sem diretorio (geral)';

  @override
  String get recording_saveIn => 'Salvar em';

  @override
  String recording_chunkInfo(String current, String sent) {
    return 'Chunk $current | $sent enviados';
  }

  @override
  String get recording_recordOrAttach => 'Grave ou anexe um arquivo de audio';

  @override
  String get recording_uploadingFile => 'Enviando arquivo...';

  @override
  String get recording_uploadingRecording => 'Enviando gravacao...';

  @override
  String get recording_preparing => 'Preparando...';

  @override
  String recording_chunksProgress(String current, String total) {
    return '$current / $total chunks';
  }

  @override
  String get recording_doNotClose => 'Nao feche o aplicativo';

  @override
  String get study_title => 'Material de Estudo';

  @override
  String get study_downloads => 'Downloads';

  @override
  String get study_downloadPdf => 'Baixar PDF';

  @override
  String get study_downloadAnki => 'Baixar Anki (.apkg)';

  @override
  String get study_openMindMap => 'Abrir Mapa Mental (HTML)';

  @override
  String get study_tabSummary => 'Resumo';

  @override
  String get study_tabFlashcards => 'Flashcards';

  @override
  String get study_tabMindMap => 'Mapa Mental';

  @override
  String get study_tabReview => 'Revisao';

  @override
  String get study_tabChat => 'Chat';

  @override
  String get study_noSummary => 'Nenhum resumo disponivel.';

  @override
  String get study_noFlashcards => 'Nenhum flashcard disponivel.';

  @override
  String get study_noMindMap => 'Nenhum mapa mental disponivel.';

  @override
  String get study_noReviewCards => 'Nenhum flashcard para revisar.';

  @override
  String get study_tapToReveal => 'Toque para ver resposta';

  @override
  String get study_tapToQuestion => 'Toque para ver pergunta';

  @override
  String get study_question => 'PERGUNTA';

  @override
  String get study_answer => 'RESPOSTA';

  @override
  String get study_chatPlaceholder => 'Pergunte sobre seus materiais';

  @override
  String get study_chatHint =>
      'O chatbot usa IA para responder com base no conteudo da aula';

  @override
  String get study_downloadError => 'Nao foi possivel abrir o link de download';

  @override
  String get study_downloadsAvailable => 'Materiais disponiveis para download';

  @override
  String get study_mindMapTitle => 'Mapa Mental';

  @override
  String get study_mindMapNote =>
      'O mapa mental acima esta em formato Mermaid.js. Em breve sera renderizado visualmente.';

  @override
  String get study_noAnswer => 'Sem resposta';

  @override
  String get study_chatAskHint => 'Pergunte algo sobre a aula...';

  @override
  String study_cardInterval(String days, String ef) {
    return 'Intervalo: $days dia(s) | EF: $ef';
  }

  @override
  String get study_reviewWrong => 'Errei';

  @override
  String get study_reviewHard => 'Dificil';

  @override
  String get study_reviewGood => 'Bom';

  @override
  String get study_reviewEasy => 'Facil';

  @override
  String get directory_newSub => 'Novo sub-diretorio';

  @override
  String get directory_rename => 'Renomear';

  @override
  String get directory_delete => 'Deletar';

  @override
  String get directory_loadError => 'Erro ao carregar aulas';

  @override
  String get directory_empty => 'Diretorio vazio';

  @override
  String get directory_record => 'Gravar';

  @override
  String get directory_renameDlg => 'Renomear Diretorio';

  @override
  String get directory_deleteDlg => 'Deletar Diretorio';

  @override
  String get directory_cancel => 'Cancelar';

  @override
  String get directory_create => 'Criar';

  @override
  String get subscription_notConfigured =>
      'Plano ainda nao configurado no Stripe.';

  @override
  String get subscription_title => 'Planos Alepha';

  @override
  String get subscription_currentPlan => 'Plano atual';

  @override
  String common_error(String message) {
    return 'Erro: $message';
  }

  @override
  String get common_google => 'Google';
}

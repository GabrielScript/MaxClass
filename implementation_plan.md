# Planejamento: Refatoração UI/UX e Correções de Funcionalidades

A pedido do usuário, o sistema passará por uma refatoração de design e correções de funcionalidades baseadas em regras profissionais de design. **Nenhum código será escrito até a aprovação deste plano.**

## User Review Required

> [!WARNING]
> Permissão de Microfone no Chrome: Navegadores Web exigem um contexto seguro (HTTPS) ou requisições estritamente em `localhost` para uso de hardware (Microfone). Sendo assim, o conserto exigirá certificar que o flutter web está acessando via localhost sem IP interno, ou injetar uma flag local no Chrome durante o desenvolvimento (`--unsafely-treat-insecure-origin-as-secure`). 

> [!IMPORTANT]
> Identidade Visual Ouro e Preto: Como conversado no início do projeto, a paleta Ouro e Preto. Sugiro um tema dark Premium profundo (ex: fundo da tela `#121212` em vez de totalmente preto `#000000`, conforme boas práticas), com sotaques (accents) em Dourado para call-to-actions, e uso de "Glassmorphism" sutil. Está de acordo?

## Proposed Changes

### Estrutura de Diretórios
- Organizar fisicamente os diretórios que o usuário pediu, seguindo Feature-First ou Clean Architecture (`lib/core`, `lib/features/auth`, `lib/features/profile`, etc).
- Assegurar que os arquivos vitais estejam corretos.

### Tema Claro e Escuro (Light/Dark Mode)
- **Implementação**: Instanciar e preencher os parâmetros de `theme` e `darkTheme` no `MaterialApp`.
- **Toggle**: Implementar a lógica de switch de tema com salvamento de contexto (persistir se é Light ou Dark para as próximas vezes que abrir).
- **Contraste**: O modo escuro usará cores tonais desaturadas (evitando inversões absolutas de cor que quebram acessibilidade). Taxa mínima 4.5:1 entre textos normais e fundos.

### Botões da Sessão de Perfil
- Mapear cada elemento interativo da página `profile_screen.dart` e designar funções, roteamento e estados de loading.
- Assegurar que possuem a semântica correta e *feedback* (Ripple effect, tap-feedback de no máx 100ms).

### Refatoração de UI/UX Geral (Premium Setup)
- **Zonas de Toque (Fitts' Law)**: Garantir que todo botão e ícone interativo possua área de no mínimo 48x48 dp (padrão Android MD3) ou 44x44 pt (padrão iOS).
- **Tipografia Escalonada**: Implementar hierarchy no texto usando pesos corretos (Bold Theming para Headers, Regular para leitura) sem ignorar as diferenças de escala de fontes dinâmicas do usuário.
- **Micro-interações (Animações)**: Transições e efeitos durando de 150-300ms, sem transições lineares bruscas, usando molas (spring-physics) onde for agradável (como expansão de cards).

## Verification Plan

### Manual Verification
1. Ao realizar alterações no código, testar emulador Android e Web simultaneamente.
2. Alterar o tema central e verificar se todas as telas respeitam as cores imediatamente (sem reiniciar o build).
3. Testar a requisição de gravação de áudio no Chrome configurado para ver se o Google Libera a permissão.
4. Clicar sobre qualquer botão do Profile e inspecionar a rota destino.

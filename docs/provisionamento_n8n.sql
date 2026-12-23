-- =============================================================================
-- provisionamento_n8n.sql — estrutura de banco da Giulia (n8n)
-- =============================================================================
--
-- O QUE É
--   Cria no projeto Supabase de uma terapeuta tudo o que a Giulia usa no banco:
--   o schema sales_agent (fila de mensagens, memória, cobranças, configuração
--   do negócio e horários), a tabela public.knowledge_base_text, a função
--   public.get_knowledge_base, o papel sales_agent_api e as permissões.
--   Só estrutura: nenhum dado. Os valores de cada terapeuta (preços, horários,
--   textos da base) entram no onboarding.
--
-- QUANDO RODAR
--   Num projeto novo, DEPOIS das migrations do CRM (supabase db push).
--   Depende de public.organizations, public.profiles e auth.uid().
--
-- COMO RODAR
--   SQL Editor do Supabase -> New query -> colar o arquivo inteiro -> Run.
--   Se o Supabase avisar que "a query cria uma tabela sem RLS", escolha
--   "Run without RLS": o próprio arquivo liga o RLS de todas as tabelas
--   (seção 10).
--   Pode rodar mais de uma vez: tudo usa IF NOT EXISTS / OR REPLACE.
--
-- DE ONDE VEIO
--   Gerado em 01/10/2026 a partir do banco do projeto da Vanessa
--   (TerapIA-CRM, sa-east-1), pela leitura do catálogo do Postgres.
--   Substitui a versão de setembro, que cobria só a knowledge_base_text e
--   trazia uma get_knowledge_base antiga (sem business_config e sem os
--   blocos de preços e horários).
--   Fora de propósito: busca vetorial (knowledge_base, search_knowledge_base,
--   extensão vector) — tarefa 3.1d.
--   Atualizado em 02/10/2026 (tarefa 3.10): regras de reagendamento e de nova
--   consulta inicial na business_config, sinal usado em cobrancas.usada_em e
--   a view business_config_runtime com as colunas novas (seção 4b). A tabela
--   sales_agent.agendamentos, criada e removida no mesmo dia, não faz parte:
--   as consultas ficam registradas na própria agenda Google (Decisão #25).
--   Atualizado em 03/10/2026 (tarefa 3.15.1): prazo do PIX na business_config
--   (validade_pix_horas), cobrancas.expira_em, a função fmt_data_hora e a view
--   business_config_runtime com a coluna nova (seção 4c).
--   Atualizado em 06/10/2026 (tarefa 3.15.2): situações permitidas da
--   cobrança, order_id único, cobrancas.confirmado_por (seção 4d) e as funções
--   registrar_pagamento e marcar_expirada (seção 8), que são o único caminho
--   para mudar a situação de uma cobrança.
--   Atualizado em 06/10/2026 (tarefa 3.15.3): funções faixas_de_inicio e
--   agenda_horarios (seção 8), as regras de horário num lugar só. O caminho
--   principal (sugestões) e a entrada interna (conferir horário pedido) usam
--   as duas; os nós Calcular Horarios e Conferir Regras não calculam mais.
--   Atualizado em 09/10/2026 (tarefa 3.18): registro de fatos da conversa
--   (sales_agent.fatos_conversa), business_config.validade_fatos_dias, a view
--   business_config_runtime com a coluna nova, agenda_horarios com 3 sugestões
--   (uma por dia) e as funções dia_iso, registrar_fatos_mensagem,
--   situacao_da_conversa, fatos_e_etapa e registrar_fatos_resposta.
--   Atualizado em 11/10/2026 (tarefa 3.18): agenda_horarios com sugestões em
--   períodos diferentes (no máximo 2 no mesmo dia) e o parâmetro p_filtro
--   (período, dia da semana ou data pedidos pela cliente) — a versão antiga,
--   de 4 parâmetros, é removida; as funções periodos_do_dia, proxima_data,
--   fmt_motivo e fmt_sugestoes; registrar_fatos_mensagem usa a proxima_data;
--   fatos_e_etapa devolve horarios_pedidos (horários livres do período ou
--   dia pedido).
--   Atualizado em 20/10/2026 (tarefa 3.18): agenda_horarios com o pedido por
--   dia — dia da semana: a próxima ocorrência primeiro, completada pelas
--   seguintes, sem pular nenhuma com vaga; data: só ela (sem vaga, a Giulia
--   recebe a lista geral).
--   Atualizado em 20/10/2026 (tarefa 3.18, bug #28): registrar_fatos_resposta
--   reconhece a hora até 100 caracteres depois da data, sem outra data no meio.
--   Atualizado em 23/10/2026 (tarefa 3.18, fase B): situacao_da_conversa
--   (linhas que só informam fatos, hesitação tira do Fechamento, devolve
--   valores_informados, perfil_a_confirmar e perfil_caso, linha da etapa
--   fora_do_perfil); fatos_e_etapa (linha do dia da semana que não bate com a
--   data, devolve perfil_whatsapp_fora); registrar_fatos_mensagem grava
--   nome_informado e a regra chk_fato_tipo_valor o aceita (seção 4f, recriada
--   a cada execução); business_config.genero_atendido (padrão "todos") e a view
--   business_config_runtime com a coluna nova; função caso_do_nome.
--   Atualizado em 02/12/2026 (tarefa 3.18, fase D, migrations de 28/10 a
--   27/11): quando ela pode ou prefere (fato preferencia_horario na regra
--   chk_fato_tipo_valor; funções hora_do_texto, ultimo_dia_para_marcar,
--   corte_dos_fatos, hora_no_expediente, na_faixa, faixa_permite, fmt_faixa e
--   preferencia_nova; agenda_horarios com faixa de horário e "a partir de");
--   montagem do prompt pela situação (falou_de_horarios, situacao_da_conversa
--   e fatos_e_etapa); antecedência sem motivo para a cliente (fmt_motivo com
--   2 parâmetros — a versão antiga, de 1, é removida — e get_knowledge_base
--   com a antecedência mínima só para responder quando perguntarem);
--   conferência da resposta antes do envio (tabela conferencias_resposta, com
--   a regra chk_conferencia_resultado recriada a cada execução, seção 4g;
--   funções horarios_no_texto, ferramentas_da_giulia, ferramenta_conhecida,
--   ferramenta_age, nomes_internos_no_texto e conferir_resposta;
--   registrar_fatos_resposta usa a horarios_no_texto).
--   Atualizado em 08/12/2026 (tarefa 3.13): confirmação do agendamento montada
--   pelo sistema (business_config.nome_exibicao, instrucoes_online e
--   instrucoes_presencial, opcionais, com as regras chk_nome_exibicao,
--   chk_instrucoes_online e chk_instrucoes_presencial, seção 4h); a view
--   business_config_runtime traz no fim atende_online, atende_presencial,
--   plataforma_online, endereco, observacao_endereco e os três campos novos.
--   Atualizado em 09/12/2026 (tarefa 3.3, mapa dos alertas): destino dos
--   alertas como configuração (business_config.telegram_chat_terapeuta e
--   telegram_chat_operacao, opcionais, com as regras chk_telegram_chat_*,
--   seção 4i); a view business_config_runtime traz os dois no fim e mais
--   chat_alerta_terapeuta e prefixo_alerta_terapeuta (regra do chat vazio).
--   Numa terapeuta nova, preencher telegram_chat_operacao com o chat da
--   operação da Lunea.
--   Atualizado em 10/12/2026 (tarefa 1.7, mídia sem texto): processed_messages
--   ganha midia_tipo (tipo da mídia, como a Meta manda; seção 4j), gravada
--   pelo "Guardar na Fila" e lida pelo "Juntar Mensagens" para saber se veio
--   imagem ou documento enquanto a cliente aguarda o pagamento.
--   Atualizado em 12/12/2026 (conferência da resposta): a conferir_resposta
--   reprova a resposta vazia (motivo resposta_vazia; seção 4k recria a regra
--   chk_conferencia_motivos com o motivo novo).
--   Atualizado em 21/12/2026 (tarefa 3.19, horário reservado enquanto o PIX
--   vale; migrations reserva, modalidade e modalidade_pix): cobrancas ganha
--   reserva_inicio, reserva_evento_id e reserva_liberada_em (seção 4l); a
--   agenda_horarios reconhece o evento de reserva (marca giulia_reserva) e
--   devolve reservas, reservado e reservas_a_conferir; a situacao_da_conversa
--   diz na linha do horário escolhido se ele está reservado e a modalidade (ou
--   que falta perguntar, sem segurar o PIX), e devolve reserva, modalidade e
--   pix_sem_reserva; fato modalidade na regra chk_fato_tipo_valor (seção 4f),
--   gravado pela registrar_fatos_mensagem.
--   Atualizado em 22/12/2026 (script de vendas; migrations ja_conhece,
--   ja_conhece_uma_pergunta e script_de_vendas): a situacao_da_conversa limita
--   as perguntas antes da oferta (no máximo duas; uma para quem quer marcar;
--   nenhuma para quem quer marcar e já conhece o trabalho ou já contou o
--   problema) e devolve oferta_direta e ja_conhece. As respostas da Giulia são
--   contadas pelo histórico e pela conferencias_resposta, o menor dos dois.
--   Numa terapeuta nova, preencher também: business_config.nome_exibicao e
--   descricao_consulta_inicial (o que ela leva da consulta), e na
--   knowledge_base_text os textos das categorias "apresentacao" e "prova" (a
--   frase com a experiência dela, dita na oferta; sem ela, a oferta sai sem a
--   frase). Nada disso fica no prompt.
--
-- AO MUDAR A ESTRUTURA DA GIULIA
--   Toda tabela, coluna, índice ou função nova no banco da Vanessa precisa
--   entrar aqui também, senão o projeto da próxima terapeuta nasce diferente.
-- =============================================================================



-- 1. Preparação ----------------------------------------------------------------

SET check_function_bodies = off;
CREATE SCHEMA IF NOT EXISTS sales_agent;


-- 2. Papel de acesso mínimo da Giulia (Decisão #11) -----------------------------
-- PENDENTE: hoje o n8n entra no banco com o usuário postgres (administrador),
-- e não com este papel. Ver a tarefa 3.9 do ROADMAP.md e o bug #15.

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sales_agent_api') THEN
    CREATE ROLE sales_agent_api NOLOGIN;
  END IF;
END $do$;


-- 3. Sequências (antes das tabelas, porque os DEFAULT usam nextval) ------------

CREATE SEQUENCE IF NOT EXISTS sales_agent.cobrancas_id_seq AS bigint START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1;

CREATE SEQUENCE IF NOT EXISTS sales_agent.conferencias_resposta_id_seq AS bigint START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1;

CREATE SEQUENCE IF NOT EXISTS sales_agent.fatos_conversa_id_seq AS bigint START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1;

CREATE SEQUENCE IF NOT EXISTS sales_agent.n8n_chat_histories_id_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;


-- 4. Tabelas -------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.knowledge_base_text (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  organization_id uuid,
  content text NOT NULL,
  updated_at timestamp with time zone DEFAULT now(),
  category text,
  CONSTRAINT knowledge_base_text_pkey PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS sales_agent.app_config (
  chave text NOT NULL,
  valor text NOT NULL,
  atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT app_config_pkey PRIMARY KEY (chave)
);

CREATE TABLE IF NOT EXISTS sales_agent.business_config (
  organization_id uuid NOT NULL,
  consulta_total numeric(10,2) NOT NULL,
  sinal numeric(10,2) NOT NULL,
  tratamento_medio numeric(10,2),
  moeda text DEFAULT 'BRL'::text NOT NULL,
  duracao_consulta_minutos integer DEFAULT 120 NOT NULL,
  descricao_consulta_inicial text,
  observacao_tratamento text,
  atende_online boolean DEFAULT true NOT NULL,
  plataforma_online text,
  atende_presencial boolean DEFAULT false NOT NULL,
  cidade text,
  endereco text,
  observacao_endereco text,
  forma_pagamento_sinal text DEFAULT 'PIX'::text NOT NULL,
  quando_pagar_restante text,
  formas_pagamento_restante text,
  aceita_parcelamento boolean DEFAULT false NOT NULL,
  parcelamento_max_vezes integer,
  aceita_convenio boolean DEFAULT false NOT NULL,
  observacoes_precos text,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by uuid,
  antecedencia_minima_horas integer DEFAULT 24 NOT NULL,
  janela_maxima_dias integer DEFAULT 30 NOT NULL,
  observacoes_horarios text,
  intervalo_entre_consultas_minutos integer DEFAULT 0 NOT NULL,
  CONSTRAINT chk_alguma_modalidade CHECK ((atende_online OR atende_presencial)),
  CONSTRAINT chk_antecedencia CHECK (((antecedencia_minima_horas >= 0) AND (antecedencia_minima_horas <= 720))),
  CONSTRAINT chk_duracao CHECK (((duracao_consulta_minutos >= 15) AND (duracao_consulta_minutos <= 480))),
  CONSTRAINT chk_forma_sinal CHECK ((forma_pagamento_sinal = 'PIX'::text)),
  CONSTRAINT chk_intervalo CHECK (((intervalo_entre_consultas_minutos >= 0) AND (intervalo_entre_consultas_minutos <= 480))),
  CONSTRAINT chk_janela CHECK (((janela_maxima_dias >= 1) AND (janela_maxima_dias <= 365))),
  CONSTRAINT chk_online_plataforma CHECK (((NOT atende_online) OR (plataforma_online IS NOT NULL))),
  CONSTRAINT chk_parcelamento CHECK (((NOT aceita_parcelamento) OR (parcelamento_max_vezes IS NOT NULL))),
  CONSTRAINT chk_parcelas_faixa CHECK (((parcelamento_max_vezes IS NULL) OR ((parcelamento_max_vezes >= 2) AND (parcelamento_max_vezes <= 24)))),
  CONSTRAINT chk_presencial_end CHECK (((NOT atende_presencial) OR (endereco IS NOT NULL))),
  CONSTRAINT chk_sinal_menor CHECK ((sinal <= consulta_total)),
  CONSTRAINT chk_sinal_positivo CHECK ((sinal > (0)::numeric)),
  CONSTRAINT chk_total_positivo CHECK ((consulta_total > (0)::numeric)),
  CONSTRAINT chk_tratamento CHECK (((tratamento_medio IS NULL) OR (tratamento_medio > (0)::numeric))),
  CONSTRAINT business_config_pkey PRIMARY KEY (organization_id)
);

CREATE TABLE IF NOT EXISTS sales_agent.cobranca_tipos (
  tipo text NOT NULL,
  descricao text NOT NULL,
  valor_centavos integer NOT NULL,
  expira_horas integer DEFAULT 36 NOT NULL,
  ativo boolean DEFAULT true NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by text,
  CONSTRAINT cobranca_tipos_expira_horas_check CHECK ((expira_horas > 0)),
  CONSTRAINT cobranca_tipos_valor_centavos_check CHECK ((valor_centavos > 0)),
  CONSTRAINT cobranca_tipos_pkey PRIMARY KEY (tipo)
);

CREATE TABLE IF NOT EXISTS sales_agent.cobrancas (
  id bigint DEFAULT nextval('sales_agent.cobrancas_id_seq'::regclass) NOT NULL,
  telefone text NOT NULL,
  order_id text NOT NULL,
  charge_id text,
  valor integer NOT NULL,
  status text DEFAULT 'pendente'::text NOT NULL,
  criada_em timestamp with time zone DEFAULT now() NOT NULL,
  paga_em timestamp with time zone,
  CONSTRAINT cobrancas_pkey PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS sales_agent.conferencias_resposta (
  id bigint DEFAULT nextval('sales_agent.conferencias_resposta_id_seq'::regclass) NOT NULL,
  telefone text NOT NULL,
  wamid text,
  execucao text,
  tentativa smallint NOT NULL,
  aprovada boolean NOT NULL,
  motivos text[] DEFAULT '{}'::text[] NOT NULL,
  acao text NOT NULL,
  detalhes jsonb,
  texto text,
  criado_em timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT conferencias_resposta_pkey PRIMARY KEY (id),
  CONSTRAINT chk_conferencia_tentativa CHECK ((tentativa = ANY (ARRAY[1, 2]))),
  CONSTRAINT chk_conferencia_motivos CHECK ((motivos <@ ARRAY['resposta_vazia'::text, 'nome_interno'::text, 'horario_fora_da_lista'::text, 'lista_nao_oferecida'::text])),
  CONSTRAINT chk_conferencia_acao CHECK ((acao = ANY (ARRAY['enviar'::text, 'refazer'::text, 'mensagem_padrao'::text]))),
  CONSTRAINT chk_conferencia_texto CHECK (((NOT aprovada) OR (texto IS NULL)))
);

CREATE TABLE IF NOT EXISTS sales_agent.fatos_conversa (
  id bigint DEFAULT nextval('sales_agent.fatos_conversa_id_seq'::regclass) NOT NULL,
  telefone text NOT NULL,
  tipo text NOT NULL,
  valor text,
  horario timestamp with time zone,
  valor_consulta numeric(10,2),
  detalhes jsonb,
  origem text NOT NULL,
  wamid text,
  criado_em timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT fatos_conversa_pkey PRIMARY KEY (id),
  CONSTRAINT chk_fato_origem CHECK ((origem = ANY (ARRAY['classificador'::text, 'sistema'::text, 'meta'::text])))
);

CREATE TABLE IF NOT EXISTS sales_agent.horarios_atendimento (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  organization_id uuid NOT NULL,
  dia_semana smallint NOT NULL,
  hora_inicio time without time zone NOT NULL,
  hora_fim time without time zone NOT NULL,
  CONSTRAINT chk_dia CHECK (((dia_semana >= 1) AND (dia_semana <= 7))),
  CONSTRAINT chk_ordem CHECK ((hora_inicio < hora_fim)),
  CONSTRAINT horarios_atendimento_pkey PRIMARY KEY (id),
  CONSTRAINT uq_bloco UNIQUE (organization_id, dia_semana, hora_inicio)
);

CREATE TABLE IF NOT EXISTS sales_agent.n8n_chat_histories (
  id integer DEFAULT nextval('sales_agent.n8n_chat_histories_id_seq'::regclass) NOT NULL,
  session_id character varying NOT NULL,
  message jsonb NOT NULL,
  CONSTRAINT n8n_chat_histories_pkey PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS sales_agent.processed_messages (
  message_id text NOT NULL,
  received_at timestamp with time zone DEFAULT now() NOT NULL,
  status text DEFAULT 'received'::text NOT NULL,
  processed_at timestamp with time zone,
  telefone text,
  enviada_em timestamp with time zone,
  texto text,
  agrupada_em text,
  CONSTRAINT processed_messages_status_chk CHECK ((status = ANY (ARRAY['received'::text, 'processed'::text]))),
  CONSTRAINT processed_messages_pkey PRIMARY KEY (message_id)
);


-- 4b. Colunas da tarefa 3.10 (02/10/2026) ---------------------------------------
-- Acrescentadas com ALTER, e não dentro do CREATE TABLE acima, para que o
-- arquivo também atualize um banco montado com a versão anterior dele.

ALTER TABLE sales_agent.business_config
  ADD COLUMN IF NOT EXISTS antecedencia_reagendamento_horas integer DEFAULT 24 NOT NULL,
  ADD COLUMN IF NOT EXISTS limite_reagendamentos integer,
  ADD COLUMN IF NOT EXISTS intervalo_nova_consulta_dias integer DEFAULT 90 NOT NULL;

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_antecedencia_reagendamento' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_antecedencia_reagendamento CHECK (((antecedencia_reagendamento_horas >= 0) AND (antecedencia_reagendamento_horas <= 720)));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_limite_reagendamentos' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_limite_reagendamentos CHECK (((limite_reagendamentos IS NULL) OR (limite_reagendamentos >= 0)));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_intervalo_nova_consulta' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_intervalo_nova_consulta CHECK (((intervalo_nova_consulta_dias >= 0) AND (intervalo_nova_consulta_dias <= 3650)));
  END IF;
END $do$;

ALTER TABLE sales_agent.cobrancas
  ADD COLUMN IF NOT EXISTS usada_em timestamp with time zone;


-- 4c. Colunas da tarefa 3.15.1 (03/10/2026) -------------------------------------
-- Prazo do PIX definido por nós: informado ao banco na criação e guardado na
-- cobrança. Ao banco só se pergunta se o PIX foi pago.

ALTER TABLE sales_agent.business_config
  ADD COLUMN IF NOT EXISTS validade_pix_horas integer DEFAULT 24 NOT NULL;

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_validade_pix' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_validade_pix CHECK (((validade_pix_horas >= 1) AND (validade_pix_horas <= 720)));
  END IF;
END $do$;

ALTER TABLE sales_agent.cobrancas
  ADD COLUMN IF NOT EXISTS expira_em timestamp with time zone;


-- 4d. Situação da cobrança protegida — tarefa 3.15.2 (06/10/2026) ---------------
-- Lista fechada de situações, um registro por pedido do banco e quem confirmou
-- o pagamento. As mudanças de situação são feitas pelas funções da seção 8.

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_status_cobranca' AND conrelid = 'sales_agent.cobrancas'::regclass) THEN
    ALTER TABLE sales_agent.cobrancas ADD CONSTRAINT chk_status_cobranca CHECK ((status = ANY (ARRAY['pendente'::text, 'paga'::text, 'expirada'::text, 'estornada'::text])));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_cobrancas_order_id' AND conrelid = 'sales_agent.cobrancas'::regclass) THEN
    ALTER TABLE sales_agent.cobrancas ADD CONSTRAINT uq_cobrancas_order_id UNIQUE (order_id);
  END IF;
END $do$;

ALTER TABLE sales_agent.cobrancas
  ADD COLUMN IF NOT EXISTS confirmado_por text;

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_confirmado_por' AND conrelid = 'sales_agent.cobrancas'::regclass) THEN
    ALTER TABLE sales_agent.cobrancas ADD CONSTRAINT chk_confirmado_por CHECK (((confirmado_por IS NULL) OR (confirmado_por = ANY (ARRAY['cliente'::text, 'aviso'::text, 'varredura'::text]))));
  END IF;
END $do$;


-- 4e. Validade dos fatos da conversa — tarefa 3.18 (09/10/2026) --------------------
-- Por quantos dias um fato da conversa ainda conduz a conversa (padrão 30).

ALTER TABLE sales_agent.business_config
  ADD COLUMN IF NOT EXISTS validade_fatos_dias integer DEFAULT 30 NOT NULL;

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_validade_fatos' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_validade_fatos CHECK (((validade_fatos_dias >= 1) AND (validade_fatos_dias <= 365)));
  END IF;
END $do$;


-- 4f. Perfil atendido — tarefa 3.18 (21 e 22/10/2026) -----------------------------
-- Regra de tipos e valores dos fatos da conversa, com o fato nome_informado e,
-- desde 28/10/2026, o fato preferencia_horario (quando ela pode ou prefere) e,
-- desde 21/12/2026, o fato modalidade (online ou presencial, tarefa 3.19).
-- A lista de tipos e de valores permitidos fica só aqui: as funções tentam
-- gravar e descartam o que esta regra recusar. Recriada a cada execução, para
-- que o arquivo também atualize um banco montado com a versão anterior dele.

ALTER TABLE sales_agent.fatos_conversa DROP CONSTRAINT IF EXISTS chk_fato_tipo_valor;
ALTER TABLE sales_agent.fatos_conversa ADD CONSTRAINT chk_fato_tipo_valor CHECK ((
       ((tipo = ANY (ARRAY['problema_contado'::text, 'vai_pensar'::text])) AND (valor = 'sim'::text))
    OR ((tipo = ANY (ARRAY['decidiu'::text, 'fora_do_perfil'::text, 'conhece_trabalho'::text, 'ja_fez_terapia'::text])) AND (valor = ANY (ARRAY['sim'::text, 'nao'::text])))
    OR ((tipo = 'objecao'::text) AND (valor = ANY (ARRAY['preco'::text, 'tempo'::text, 'outra_pessoa'::text, 'duvida_terapia'::text, 'outra'::text])))
    OR ((tipo = 'horario_escolhido'::text) AND (horario IS NOT NULL))
    OR ((tipo = 'valores_informados'::text) AND (valor_consulta IS NOT NULL))
    OR (tipo = 'horarios_oferecidos'::text)
    OR ((tipo = 'origem_anuncio'::text) AND (detalhes IS NOT NULL))
    OR ((tipo = 'nome_informado'::text) AND (valor = ANY (ARRAY['feminino'::text, 'masculino'::text, 'ambos'::text])))
    OR ((tipo = 'preferencia_horario'::text) AND (detalhes IS NOT NULL))
    OR ((tipo = 'modalidade'::text) AND (valor = ANY (ARRAY['online'::text, 'presencial'::text])))
  ));

-- Gênero que a terapeuta atende. Padrão "todos": terapeuta nova começa sem
-- conferência pelo nome. O valor de cada terapeuta entra no onboarding.

ALTER TABLE sales_agent.business_config
  ADD COLUMN IF NOT EXISTS genero_atendido text DEFAULT 'todos'::text NOT NULL;

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_genero_atendido' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_genero_atendido CHECK ((genero_atendido = ANY (ARRAY['mulheres'::text, 'homens'::text, 'todos'::text])));
  END IF;
END $do$;


-- 4g. Conferência da resposta — tarefa 3.18, fase D2 (23/11/2026) ----------------
-- Regra do registro das conferências: resposta aprovada é sempre enviada;
-- reprovada só é enviada na 2ª tentativa e só quando o único motivo é a lista
-- não oferecida. Recriada a cada execução, para que o arquivo também atualize
-- um banco montado com a versão anterior dele.

ALTER TABLE sales_agent.conferencias_resposta DROP CONSTRAINT IF EXISTS chk_conferencia_resultado;
ALTER TABLE sales_agent.conferencias_resposta ADD CONSTRAINT chk_conferencia_resultado CHECK (
  (aprovada = (cardinality(motivos) = 0))
  AND ((NOT aprovada) OR (acao = 'enviar'::text))
  AND ((acao <> 'enviar'::text) OR aprovada OR ((tentativa = 2) AND (motivos = ARRAY['lista_nao_oferecida'::text])))
);


-- 4h. Confirmação do agendamento — tarefa 3.13 (08/12/2026) -----------------------
-- Quando a consulta é marcada, o sistema monta a confirmação com o nome da
-- terapeuta, o local (endereço ou plataforma) e as instruções da modalidade.
-- Os três campos são opcionais. Limites: o nome cabe numa frase; as instruções
-- cabem com folga numa mensagem do WhatsApp (4.096 caracteres) com o resto.

ALTER TABLE sales_agent.business_config
  ADD COLUMN IF NOT EXISTS nome_exibicao text,
  ADD COLUMN IF NOT EXISTS instrucoes_online text,
  ADD COLUMN IF NOT EXISTS instrucoes_presencial text;

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_nome_exibicao' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_nome_exibicao CHECK ((nome_exibicao IS NULL) OR (char_length(btrim(nome_exibicao)) BETWEEN 1 AND 80));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_instrucoes_online' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_instrucoes_online CHECK ((instrucoes_online IS NULL) OR (char_length(btrim(instrucoes_online)) BETWEEN 1 AND 1500));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_instrucoes_presencial' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_instrucoes_presencial CHECK ((instrucoes_presencial IS NULL) OR (char_length(btrim(instrucoes_presencial)) BETWEEN 1 AND 1500));
  END IF;
END $do$;


-- 4i. Destino dos alertas — tarefa 3.3 (09/12/2026) --------------------------------
-- Cada alerta vai para a terapeuta, para a operação ou para as duas, pelo
-- Telegram (mesmo robô). Chat da terapeuta vazio: os alertas dela vão para a
-- operação, marcados (regra na view, seção 9).

ALTER TABLE sales_agent.business_config
  ADD COLUMN IF NOT EXISTS telegram_chat_terapeuta text,
  ADD COLUMN IF NOT EXISTS telegram_chat_operacao text;

-- O chat do Telegram é um número (negativo para grupos).
DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_telegram_chat_terapeuta' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_telegram_chat_terapeuta CHECK ((telegram_chat_terapeuta IS NULL) OR (telegram_chat_terapeuta ~ '^-?[0-9]{1,20}$'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_telegram_chat_operacao' AND conrelid = 'sales_agent.business_config'::regclass) THEN
    ALTER TABLE sales_agent.business_config ADD CONSTRAINT chk_telegram_chat_operacao CHECK ((telegram_chat_operacao IS NULL) OR (telegram_chat_operacao ~ '^-?[0-9]{1,20}$'));
  END IF;
END $do$;


-- 4j. Tipo da mídia da mensagem — tarefa 1.7 (10/12/2026) ------------------------
-- Imagem ou documento enquanto a cliente aguarda o pagamento conta como aviso
-- de pagamento: o workflow confere no banco antes da Giulia.

ALTER TABLE sales_agent.processed_messages
  ADD COLUMN IF NOT EXISTS midia_tipo text;


-- 4k. Resposta vazia na conferência (12/12/2026) ----------------------------------
-- A conferir_resposta reprova a resposta sem nenhum texto (resposta_vazia).
-- Recriada a cada execução, para que o arquivo também atualize um banco
-- montado com a versão anterior dele.

ALTER TABLE sales_agent.conferencias_resposta DROP CONSTRAINT IF EXISTS chk_conferencia_motivos;
ALTER TABLE sales_agent.conferencias_resposta ADD CONSTRAINT chk_conferencia_motivos CHECK ((motivos <@ ARRAY['resposta_vazia'::text, 'nome_interno'::text, 'horario_fora_da_lista'::text, 'lista_nao_oferecida'::text]));


-- 4l. Horário reservado enquanto o PIX vale — tarefa 3.19 (21/12/2026) -------------
-- A cobrança guarda o horário reservado com ela, o evento da reserva na agenda
-- e quando a rotina diária apagou a reserva vencida e não paga.

ALTER TABLE sales_agent.cobrancas
  ADD COLUMN IF NOT EXISTS reserva_inicio timestamp with time zone,
  ADD COLUMN IF NOT EXISTS reserva_evento_id text,
  ADD COLUMN IF NOT EXISTS reserva_liberada_em timestamp with time zone;


-- 5. Chaves estrangeiras ---------------------------------------------------------

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'knowledge_base_text_organization_id_fkey' AND conrelid = 'public.knowledge_base_text'::regclass) THEN
    ALTER TABLE public.knowledge_base_text ADD CONSTRAINT knowledge_base_text_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;
  END IF;
END $do$;

DO $do$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'horarios_atendimento_organization_id_fkey' AND conrelid = 'sales_agent.horarios_atendimento'::regclass) THEN
    ALTER TABLE sales_agent.horarios_atendimento ADD CONSTRAINT horarios_atendimento_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES sales_agent.business_config(organization_id) ON DELETE CASCADE;
  END IF;
END $do$;


-- 6. Sequências ligadas às colunas -----------------------------------------------

ALTER SEQUENCE sales_agent.cobrancas_id_seq OWNED BY sales_agent.cobrancas.id;

ALTER SEQUENCE sales_agent.conferencias_resposta_id_seq OWNED BY sales_agent.conferencias_resposta.id;

ALTER SEQUENCE sales_agent.fatos_conversa_id_seq OWNED BY sales_agent.fatos_conversa.id;

ALTER SEQUENCE sales_agent.n8n_chat_histories_id_seq OWNED BY sales_agent.n8n_chat_histories.id;


-- 7. Índices ---------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_chat_histories_session ON sales_agent.n8n_chat_histories USING btree (session_id, id);

CREATE INDEX IF NOT EXISTS idx_cobrancas_telefone ON sales_agent.cobrancas USING btree (telefone, criada_em DESC);

CREATE INDEX IF NOT EXISTS idx_conferencias_resposta ON sales_agent.conferencias_resposta USING btree (telefone, criado_em DESC);

CREATE INDEX IF NOT EXISTS idx_fatos_conversa ON sales_agent.fatos_conversa USING btree (telefone, tipo, criado_em DESC);

CREATE INDEX IF NOT EXISTS idx_horarios_org ON sales_agent.horarios_atendimento USING btree (organization_id, dia_semana, hora_inicio);

CREATE INDEX IF NOT EXISTS idx_processed_messages_at ON sales_agent.processed_messages USING btree (received_at);

CREATE INDEX IF NOT EXISTS idx_processed_messages_fila ON sales_agent.processed_messages USING btree (telefone, enviada_em, received_at) WHERE (status = 'received'::text);

CREATE INDEX IF NOT EXISTS idx_processed_messages_status ON sales_agent.processed_messages USING btree (status, received_at);


-- 8. Funções -------------------------------------------------------------------

CREATE OR REPLACE FUNCTION sales_agent.fmt_brl(valor numeric)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT 'R$' || translate(to_char(valor, 'FM999,999,990.00'), ',.', '.,');
$function$
;

CREATE OR REPLACE FUNCTION sales_agent.fmt_dias(dias integer[])
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT string_agg(
           (ARRAY['segunda','terça','quarta','quinta','sexta','sábado','domingo'])[d],
           ', ' ORDER BY d)
  FROM unnest(dias) AS d;
$function$
;

CREATE OR REPLACE FUNCTION sales_agent.fmt_duracao(minutos integer)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT CASE
    WHEN minutos < 60     THEN minutos::text || ' minutos'
    WHEN minutos = 60     THEN '1 hora'
    WHEN minutos % 60 = 0 THEN (minutos / 60)::text || ' horas'
    ELSE (minutos / 60)::text || 'h' || lpad((minutos % 60)::text, 2, '0')
  END;
$function$
;

CREATE OR REPLACE FUNCTION sales_agent.fmt_hora(t time without time zone)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT CASE
    WHEN EXTRACT(MINUTE FROM t) = 0
      THEN to_char(t, 'FMHH24') || 'h'
    ELSE to_char(t, 'FMHH24') || 'h' || to_char(t, 'MI')
  END;
$function$
;

CREATE OR REPLACE FUNCTION sales_agent.fmt_data_hora(ts timestamp with time zone)
 RETURNS text
 LANGUAGE sql
 STABLE
AS $function$
  SELECT sales_agent.fmt_dias(ARRAY[EXTRACT(ISODOW FROM ts AT TIME ZONE 'America/Sao_Paulo')::integer])
      || ', ' || to_char(ts AT TIME ZONE 'America/Sao_Paulo', 'DD/MM')
      || ' às ' || sales_agent.fmt_hora((ts AT TIME ZONE 'America/Sao_Paulo')::time);
$function$
;

CREATE OR REPLACE FUNCTION sales_agent.fmt_horarios(org uuid)
 RETURNS text
 LANGUAGE sql
 STABLE
AS $function$
  WITH por_dia AS (
    SELECT dia_semana,
           string_agg('das ' || sales_agent.fmt_hora(hora_inicio) ||
                      ' às '  || sales_agent.fmt_hora(hora_fim),
                      ' e ' ORDER BY hora_inicio) AS faixa
    FROM sales_agent.horarios_atendimento
    WHERE organization_id = org
    GROUP BY dia_semana
  ),
  agrupado AS (
    SELECT faixa,
           min(dia_semana) AS ord,
           sales_agent.fmt_dias(array_agg(dia_semana ORDER BY dia_semana)) AS dias
    FROM por_dia
    GROUP BY faixa
  )
  SELECT string_agg(dias || ': ' || faixa, '; ' ORDER BY ord) FROM agrupado;
$function$
;

CREATE OR REPLACE FUNCTION sales_agent.touch_business_config()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$function$
;

CREATE OR REPLACE FUNCTION sales_agent.registrar_pagamento(p_order_id text, p_paga_em timestamp with time zone, p_charge_id text, p_confirmado_por text)
 RETURNS TABLE(order_id text, telefone text, mudou boolean)
 LANGUAGE sql
AS $function$
  WITH alvo AS (
    SELECT c.order_id, c.telefone
    FROM sales_agent.cobrancas c
    WHERE c.order_id = p_order_id
  ),
  mudanca AS (
    UPDATE sales_agent.cobrancas c
    SET status         = 'paga',
        paga_em        = COALESCE(p_paga_em, now()),
        charge_id      = COALESCE(NULLIF(p_charge_id, ''), c.charge_id),
        confirmado_por = p_confirmado_por
    WHERE c.order_id = p_order_id
      AND c.status IN ('pendente', 'expirada')
    RETURNING c.order_id
  )
  SELECT a.order_id, a.telefone, EXISTS (SELECT 1 FROM mudanca)
  FROM alvo a;
$function$
;

CREATE OR REPLACE FUNCTION sales_agent.marcar_expirada(p_order_id text)
 RETURNS TABLE(order_id text, telefone text, mudou boolean)
 LANGUAGE sql
AS $function$
  WITH alvo AS (
    SELECT c.order_id, c.telefone
    FROM sales_agent.cobrancas c
    WHERE c.order_id = p_order_id
  ),
  mudanca AS (
    UPDATE sales_agent.cobrancas c
    SET status = 'expirada'
    WHERE c.order_id = p_order_id
      AND c.status = 'pendente'
      AND (c.expira_em IS NULL OR c.expira_em <= now())
    RETURNING c.order_id
  )
  SELECT a.order_id, a.telefone, EXISTS (SELECT 1 FROM mudanca)
  FROM alvo a;
$function$
;

-- Faixas de início possíveis de uma consulta num dia: dentro do expediente
-- (blocos de atendimento) e fora dos intervalos proibidos.
-- Um bloco [bi, bf] permite começar de bi até bf menos a duração.
-- Cada intervalo proibido é ABERTO nas duas pontas: começar exatamente na
-- borda é permitido (encostar não é conflito). Por isso a borda fica, mesmo
-- quando sobra um único minuto de início: um vão do tamanho exato da
-- consulta é horário livre.
CREATE OR REPLACE FUNCTION sales_agent.faixas_de_inicio(p_dia date, p_blocos jsonb, p_duracao integer, p_proibido_ini timestamp with time zone[], p_proibido_fim timestamp with time zone[])
 RETURNS TABLE(inicio timestamp with time zone, fim timestamp with time zone)
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
DECLARE
  tz constant text := 'America/Sao_Paulo';
  ji timestamptz[] := '{}';
  jf timestamptz[] := '{}';
  ni timestamptz[];
  nf timestamptz[];
  b  jsonb;
  bi timestamptz;
  bf timestamptz;
  k  integer;
  m  integer;
BEGIN
  -- Janelas do expediente neste dia (1 = segunda ... 7 = domingo)
  FOR b IN
    SELECT x FROM jsonb_array_elements(COALESCE(p_blocos, '[]'::jsonb)) AS x
    WHERE (x->>'dia')::integer = EXTRACT(ISODOW FROM p_dia)::integer
    ORDER BY x->>'inicio'
  LOOP
    bi := (p_dia + (b->>'inicio')::time) AT TIME ZONE tz;
    bf := ((p_dia + (b->>'fim')::time) AT TIME ZONE tz) - make_interval(mins => p_duracao);
    IF bf >= bi THEN
      ji := ji || bi;
      jf := jf || bf;
    END IF;
  END LOOP;

  -- Tira de cada janela os intervalos proibidos
  FOR k IN 1 .. COALESCE(array_length(p_proibido_ini, 1), 0) LOOP
    ni := '{}';
    nf := '{}';
    FOR m IN 1 .. COALESCE(array_length(ji, 1), 0) LOOP
      IF p_proibido_fim[k] <= ji[m] OR p_proibido_ini[k] >= jf[m] THEN
        ni := ni || ji[m];
        nf := nf || jf[m];
      ELSE
        IF p_proibido_ini[k] >= ji[m] THEN
          ni := ni || ji[m];
          nf := nf || p_proibido_ini[k];
        END IF;
        IF p_proibido_fim[k] <= jf[m] THEN
          ni := ni || p_proibido_fim[k];
          nf := nf || jf[m];
        END IF;
      END IF;
    END LOOP;
    ji := ni;
    jf := nf;
  END LOOP;

  RETURN QUERY
    SELECT t.i, t.f
    FROM unnest(ji, jf) AS t(i, f)
    WHERE t.i <= t.f
    ORDER BY t.i;
END;
$function$
;

-- Períodos do dia, num lugar só. Usada pela agenda_horarios (sugestões) e
-- pela fatos_e_etapa (texto do período pedido).
CREATE OR REPLACE FUNCTION sales_agent.periodos_do_dia()
 RETURNS TABLE(codigo integer, nome text, de time without time zone, ate time without time zone)
 LANGUAGE sql
 IMMUTABLE
AS $function$
  VALUES (1, 'manha', NULL::time, '12:00'::time),
         (2, 'tarde', '12:00'::time, '18:00'::time),
         (3, 'noite', '18:00'::time, NULL::time);
$function$
;

-- Quando ela pode ou prefere (preferência de horário) — tarefa 3.18, 28/10/2026.

-- Hora escrita pela cliente ou pelo classificador ("19:00", "19h", "19h30", "7"),
-- lida num lugar só. NULL se não for uma hora.
CREATE OR REPLACE FUNCTION sales_agent.hora_do_texto(p_texto text)
 RETURNS time without time zone
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
DECLARE
  mh text[];
BEGIN
  mh := regexp_match(lower(btrim(COALESCE(p_texto, ''))), '^(\d{1,2})(?:\s*[:h]\s*(\d{2})?)?\s*h?$');
  IF mh IS NULL THEN
    RETURN NULL;
  END IF;
  RETURN make_time(mh[1]::integer, COALESCE(mh[2], '0')::integer, 0);
EXCEPTION WHEN OTHERS THEN
  RETURN NULL;
END;
$function$
;

-- Último dia em que se pode marcar (prazo máximo da terapeuta), num lugar só
CREATE OR REPLACE FUNCTION sales_agent.ultimo_dia_para_marcar(p_agora timestamp with time zone DEFAULT now())
 RETURNS date
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (p_agora AT TIME ZONE 'America/Sao_Paulo')::date + c.janela_maxima_dias
    FROM sales_agent.business_config_runtime AS c
   LIMIT 1;
$function$
;

-- Corte dos fatos antigos, num lugar só: fatos anteriores ao último sinal
-- usado da cliente, ou mais velhos que validade_fatos_dias, não contam
CREATE OR REPLACE FUNCTION sales_agent.corte_dos_fatos(p_telefone text, p_agora timestamp with time zone DEFAULT now())
 RETURNS timestamp with time zone
 LANGUAGE sql
 STABLE
AS $function$
  SELECT GREATEST(p_agora - make_interval(days => c.validade_fatos_dias),
                  (SELECT max(usada_em) FROM sales_agent.cobrancas WHERE telefone = p_telefone),
                  '-infinity'::timestamptz)
    FROM sales_agent.business_config_runtime AS c
   LIMIT 1;
$function$
;

-- Hora dita sem "da manhã" ou "da tarde/noite": de 1h a 11h59, se ela não cai
-- no horário de atendimento da terapeuta e a mesma hora mais 12 cai, vale a de
-- mais 12 ("depois das 7" vira 19h para quem atende à tarde e à noite).
CREATE OR REPLACE FUNCTION sales_agent.hora_no_expediente(p_hora time without time zone)
 RETURNS time without time zone
 LANGUAGE sql
 STABLE
AS $function$
  WITH b AS (
    SELECT (x->>'inicio')::time AS ini, (x->>'fim')::time AS fim
      FROM sales_agent.business_config_runtime AS c,
           jsonb_array_elements(COALESCE(c.blocos_atendimento::jsonb, '[]'::jsonb)) AS x
  )
  SELECT CASE
    WHEN p_hora >= '01:00' AND p_hora < '12:00'
     AND NOT EXISTS (SELECT 1 FROM b WHERE p_hora BETWEEN b.ini AND b.fim)
     AND EXISTS (SELECT 1 FROM b WHERE p_hora + interval '12 hours' BETWEEN b.ini AND b.fim)
    THEN p_hora + interval '12 hours'
    ELSE p_hora END;
$function$
;

-- Faixa de horário (quando ela pode ou prefere): {"periodos": ["manha", ...],
-- "inicio_min", "inicio_antes", "inicio_depois", "termino_max"} (HH:MM), todos
-- opcionais. Um início (hora local) cabe na faixa se estiver num dos períodos
-- (periodos_do_dia; sem períodos, em qualquer um) e respeitar os limites: a
-- partir de inicio_min, antes de inicio_antes, depois de inicio_depois, e
-- terminando (início + duração) até termino_max. Faixa nula: tudo cabe.
CREATE OR REPLACE FUNCTION sales_agent.na_faixa(p_hora time without time zone, p_faixa jsonb, p_duracao integer)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT p_faixa IS NULL OR (
        (jsonb_typeof(p_faixa->'periodos') IS DISTINCT FROM 'array'
         OR EXISTS (SELECT 1 FROM sales_agent.periodos_do_dia() AS p
                     WHERE p.nome IN (SELECT jsonb_array_elements_text(p_faixa->'periodos'))
                       AND (p.de IS NULL OR p_hora >= p.de)
                       AND (p.ate IS NULL OR p_hora < p.ate)))
    AND (p_faixa->>'inicio_min'    IS NULL OR p_hora >= (p_faixa->>'inicio_min')::time)
    AND (p_faixa->>'inicio_antes'  IS NULL OR p_hora <  (p_faixa->>'inicio_antes')::time)
    AND (p_faixa->>'inicio_depois' IS NULL OR p_hora >  (p_faixa->>'inicio_depois')::time)
    AND (p_faixa->>'termino_max'   IS NULL
         OR EXTRACT(EPOCH FROM p_hora) / 60 + p_duracao
            <= EXTRACT(EPOCH FROM (p_faixa->>'termino_max')::time) / 60));
$function$
;

-- Há algum início entre p_de e p_ate (minutos do dia, inclusive; NULL = sem
-- limite) que cabe na faixa (mesmas regras da na_faixa)? Conta em minutos, sem
-- passar da meia-noite. Usada para dizer por que não há horário.
CREATE OR REPLACE FUNCTION sales_agent.faixa_permite(p_de integer, p_ate integer, p_faixa jsonb, p_duracao integer)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT EXISTS (
    SELECT 1
      FROM sales_agent.periodos_do_dia() AS p
     WHERE (jsonb_typeof(p_faixa->'periodos') IS DISTINCT FROM 'array'
            OR p.nome IN (SELECT jsonb_array_elements_text(p_faixa->'periodos')))
       AND GREATEST(COALESCE(p_de, 0),
                    (EXTRACT(EPOCH FROM p.de) / 60)::integer,
                    (EXTRACT(EPOCH FROM (p_faixa->>'inicio_min')::time) / 60)::integer,
                    (EXTRACT(EPOCH FROM (p_faixa->>'inicio_depois')::time) / 60)::integer + 1)
        <= LEAST(COALESCE(p_ate, 1439),
                 (EXTRACT(EPOCH FROM p.ate) / 60)::integer - 1,
                 (EXTRACT(EPOCH FROM (p_faixa->>'inicio_antes')::time) / 60)::integer - 1,
                 (EXTRACT(EPOCH FROM (p_faixa->>'termino_max')::time) / 60)::integer - p_duracao));
$function$
;

-- Faixa de horário por extenso, para a SITUACAO_DA_CLIENTE: "à noite (a partir
-- das 18h)", "de manhã ou à tarde (até as 18h)", "com início a partir das 19h",
-- "com término até as 17h (início até as 15h)" (pela duração da consulta da
-- terapeuta), "de manhã, com término até as 10h (início até as 8h)".
CREATE OR REPLACE FUNCTION sales_agent.fmt_faixa(p_faixa jsonb, p_duracao integer)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
DECLARE
  nomes  text;
  horas  text;
  cods   integer[];
  ini    text[] := '{}';
  limite text;
  tmax   integer;
BEGIN
  IF jsonb_typeof(p_faixa) IS DISTINCT FROM 'object' THEN
    RETURN NULL;
  END IF;

  -- Períodos: os nomes e, se não houver limite de hora, as horas deles
  IF jsonb_typeof(p_faixa->'periodos') = 'array' THEN
    SELECT string_agg(CASE p.nome WHEN 'manha' THEN 'de manhã' WHEN 'tarde' THEN 'à tarde' ELSE 'à noite' END,
                      ' ou ' ORDER BY p.codigo),
           array_agg(p.codigo ORDER BY p.codigo)
      INTO nomes, cods
      FROM sales_agent.periodos_do_dia() AS p
     WHERE p.nome IN (SELECT jsonb_array_elements_text(p_faixa->'periodos'));
    IF cods[array_upper(cods, 1)] - cods[1] + 1 = array_length(cods, 1) THEN
      -- seguidos: do começo do primeiro ao fim do último
      SELECT CASE
               WHEN a.de IS NULL AND z.ate IS NULL THEN NULL
               WHEN a.de IS NULL THEN 'até as ' || sales_agent.fmt_hora(z.ate)
               WHEN z.ate IS NULL THEN 'a partir das ' || sales_agent.fmt_hora(a.de)
               ELSE 'das ' || sales_agent.fmt_hora(a.de) || ' às ' || sales_agent.fmt_hora(z.ate) END
        INTO horas
        FROM sales_agent.periodos_do_dia() AS a, sales_agent.periodos_do_dia() AS z
       WHERE a.codigo = cods[1] AND z.codigo = cods[array_upper(cods, 1)];
    ELSE
      SELECT string_agg(CASE WHEN p.de IS NULL THEN 'até as ' || sales_agent.fmt_hora(p.ate)
                              WHEN p.ate IS NULL THEN 'a partir das ' || sales_agent.fmt_hora(p.de)
                              ELSE 'das ' || sales_agent.fmt_hora(p.de) || ' às ' || sales_agent.fmt_hora(p.ate) END,
                         ' ou ' ORDER BY p.codigo)
        INTO horas
        FROM sales_agent.periodos_do_dia() AS p
       WHERE p.codigo = ANY (cods);
    END IF;
  END IF;

  -- Limites de hora
  IF p_faixa->>'inicio_min' IS NOT NULL THEN
    ini := ini || ('a partir das ' || sales_agent.fmt_hora((p_faixa->>'inicio_min')::time));
  END IF;
  IF p_faixa->>'inicio_depois' IS NOT NULL THEN
    ini := ini || ('depois das ' || sales_agent.fmt_hora((p_faixa->>'inicio_depois')::time));
  END IF;
  IF p_faixa->>'inicio_antes' IS NOT NULL THEN
    ini := ini || ('antes das ' || sales_agent.fmt_hora((p_faixa->>'inicio_antes')::time));
  END IF;
  IF cardinality(ini) > 0 THEN
    limite := 'com início ' || array_to_string(ini, ' e ');
  END IF;
  IF p_faixa->>'termino_max' IS NOT NULL THEN
    limite := COALESCE(limite || ' e término', 'com término') || ' até as '
              || sales_agent.fmt_hora((p_faixa->>'termino_max')::time);
    -- o início que ainda termina a tempo, se a faixa comporta a consulta
    tmax := (EXTRACT(EPOCH FROM (p_faixa->>'termino_max')::time) / 60)::integer - p_duracao;
    IF p_duracao IS NOT NULL AND sales_agent.faixa_permite(NULL, NULL, p_faixa, p_duracao) THEN
      limite := limite || ' (início até as ' || sales_agent.fmt_hora(make_time(tmax / 60, tmax % 60, 0)) || ')';
    END IF;
  END IF;

  RETURN CASE
    WHEN nomes IS NOT NULL AND limite IS NOT NULL THEN nomes || ', ' || limite
    WHEN nomes IS NOT NULL THEN nomes || COALESCE(' (' || horas || ')', '')
    ELSE limite END;
END;
$function$
;

-- Até 11/10/2026 a agenda_horarios tinha 4 parâmetros. Em projeto que já tem
-- a versão antiga, ela é removida: as duas juntas deixariam ambígua a chamada
-- com 4 argumentos.
DROP FUNCTION IF EXISTS sales_agent.agenda_horarios(jsonb, text, timestamp with time zone, timestamp with time zone);

-- Regras de horário da agenda, num lugar só. Usada pelo caminho principal
-- (sugestões e consultas da cliente) e pela entrada interna (conferir o
-- horário pedido). Recebe os eventos como o Google devolve e o telefone da
-- cliente; as consultas dela (marca giulia_telefone) não ocupam horário.
-- Com p_filtro (faixa de horário ou período, dia da semana, data e a partir
-- de quando, pedidos pela cliente), as sugestões saem só desse recorte (a
-- faixa é conferida pela na_faixa); sem nenhuma, motivo diz por quê. Data
-- pedida: só ela. A partir de uma data: só dali em diante (data pedida vale
-- mais). Dia da semana pedido: a próxima ocorrência primeiro, completada pelas
-- seguintes, sem pular nenhuma que tenha vaga. Devolve também o último dia do
-- prazo de marcação (ultimo_dia_para_marcar).
-- Devolve só dados; os textos para a Giulia ficam no workflow.
CREATE OR REPLACE FUNCTION sales_agent.agenda_horarios(p_eventos jsonb, p_telefone text, p_inicio timestamp with time zone DEFAULT NULL::timestamp with time zone, p_agora timestamp with time zone DEFAULT now(), p_filtro jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
  tz constant text := 'America/Sao_Paulo';
  -- Apresentação das sugestões (não é regra de negócio da terapeuta)
  passo_sugestao constant integer := 30;  -- de quanto em quanto gerar candidatos
  max_dias       constant integer := 3;   -- dias COM vaga que entram nas sugestões
  max_sugestoes  constant integer := 3;   -- total sugerido (3.18: no máximo 3 opções por vez)
  max_por_dia    constant integer := 2;   -- duas no mesmo dia, só em períodos diferentes

  cfg        record;
  blocos     jsonb;
  duracao    integer;
  intervalo  integer;
  min_horas  integer;
  minimo     timestamptz;
  limite     timestamptz;
  ultimo     date;
  hoje       date;
  inicio_sug timestamptz;
  lm         timestamp;

  ev         jsonb;
  ini        timestamptz;
  fim        timestamptz;
  pi         timestamptz[] := '{}';
  pf         timestamptz[] := '{}';
  consultas  jsonb := '[]';
  erro       text;

  dia        date;
  dias_vaga  integer := 0;
  sugestoes  jsonb := '[]';
  qtd        integer := 0;
  t          timestamptz;
  f          record;
  achou      boolean;
  per        integer;
  -- Recorte pedido pela cliente (p_filtro)
  f_faixa    jsonb;    -- faixa de horário (na_faixa)
  f_dow      integer;
  f_data     date;
  f_ini      date;     -- a partir de: data de início pedida
  semana     boolean;  -- pediu um dia da semana (sem data)
  -- Candidatos (todo início possível nos primeiros dias com vaga) e escolhidos
  c_t        timestamptz[] := '{}';
  c_dia      date[] := '{}';
  c_per      integer[] := '{}';
  s_t        timestamptz[] := '{}';
  s_dia      date[] := '{}';
  s_per      integer[] := '{}';
  n          integer;
  dist       numeric;
  melhor     integer;
  melhor_d   numeric;

  livre      boolean;
  motivo     text;
  -- Reserva enquanto o PIX vale (3.19)
  rv         record;
  reservas   jsonb := '[]';
  a_conferir jsonb := '[]';
  pi_ev      timestamptz[];
  pf_ev      timestamptz[];
  reservado  boolean := false;
BEGIN
  -- Sem valor padrão aqui: os padrões ficam nas colunas da business_config
  -- (ex.: antecedência de 24 h quando a terapeuta não preenche).
  SELECT * INTO cfg FROM sales_agent.business_config_runtime LIMIT 1;
  blocos    := COALESCE(cfg.blocos_atendimento::jsonb, '[]'::jsonb);
  duracao   := cfg.duracao_consulta_minutos;
  intervalo := cfg.intervalo_entre_consultas_minutos;
  min_horas := cfg.antecedencia_minima_horas;
  hoje      := (p_agora AT TIME ZONE tz)::date;
  minimo    := p_agora + make_interval(hours => min_horas);
  ultimo    := sales_agent.ultimo_dia_para_marcar(p_agora);
  limite    := ((ultimo + 1)::timestamp AT TIME ZONE tz) - interval '1 millisecond';

  -- Recorte pedido: faixa de horário (na_faixa; "periodo", um nome de
  -- período, vale como a faixa desse período), dia da semana (1 = segunda),
  -- data e/ou data de início (a partir de)
  IF jsonb_typeof(p_filtro) = 'object' THEN
    IF jsonb_typeof(p_filtro->'faixa') = 'object' THEN
      f_faixa := NULLIF(p_filtro->'faixa', '{}'::jsonb);
    ELSE
      SELECT jsonb_build_object('periodos', jsonb_build_array(p.nome)) INTO f_faixa
        FROM sales_agent.periodos_do_dia() AS p
       WHERE p.nome = translate(lower(btrim(COALESCE(p_filtro->>'periodo', ''))), 'ã', 'a');
    END IF;
    f_dow := CASE WHEN (p_filtro->>'dia_semana') ~ '^[1-7]$' THEN (p_filtro->>'dia_semana')::integer END;
    BEGIN
      f_data := (p_filtro->>'data')::date;
    EXCEPTION WHEN OTHERS THEN
      f_data := NULL;
    END;
    BEGIN
      f_ini := (p_filtro->>'a_partir')::date;
    EXCEPTION WHEN OTHERS THEN
      f_ini := NULL;
    END;
  END IF;
  semana := f_dow IS NOT NULL AND f_data IS NULL;
  -- Data única pedida vale mais que a data de início
  IF f_data IS NOT NULL THEN
    f_ini := NULL;
  END IF;

  -- Sugestões começam na hora cheia ou meia hora seguinte à antecedência:
  -- agora + 48 h às 13h22 vira 13h30. Evita oferecer um horário quebrado
  -- que um minuto depois já fica dentro da antecedência.
  lm         := minimo AT TIME ZONE tz;
  inicio_sug := (date_trunc('hour', lm)
                 + make_interval(mins => passo_sugestao
                     * ceil(EXTRACT(EPOCH FROM lm - date_trunc('hour', lm)) / (passo_sugestao * 60))::integer)
                ) AT TIME ZONE tz;

  -- Eventos: as consultas da cliente são listadas e não ocupam horário;
  -- os demais ocupam, expandidos pela folga entre consultas nos dois lados.
  FOR ev IN SELECT x FROM jsonb_array_elements(COALESCE(p_eventos, '[]'::jsonb)) AS x LOOP
    CONTINUE WHEN jsonb_typeof(ev) IS DISTINCT FROM 'object';
    -- Evento-mestre recorrente: a agenda não veio expandida. Falha fechada.
    IF jsonb_typeof(ev->'recurrence') = 'array' THEN
      erro := 'recorrencia';
    END IF;
    CONTINUE WHEN ev->'start' IS NULL OR ev->>'status' = 'cancelled';

    -- Dia inteiro: date começa à meia-noite; o fim (end.date) já é exclusivo.
    ini := COALESCE((ev->'start'->>'dateTime')::timestamptz,
                    (ev->'start'->>'date')::date::timestamp AT TIME ZONE tz);
    fim := COALESCE((ev->'end'->>'dateTime')::timestamptz,
                    (ev->'end'->>'date')::date::timestamp AT TIME ZONE tz,
                    ini);

    -- Reserva enquanto o PIX vale (3.19): evento com a marca giulia_reserva
    -- (o pedido do banco). Vale com o PIX pendente e no prazo, ou pago e
    -- ainda sem consulta marcada. A da própria cliente sai em "reservas" e
    -- não ocupa o horário para ela; a de outra cliente ocupa. A que não vale
    -- não ocupa; se o PIX dela ainda consta pendente e o evento cai no
    -- horário pedido, o pedido vai em "reservas_a_conferir", para perguntar
    -- ao banco antes de vender o horário. Pago e já usado: o evento é a
    -- consulta. Marca sem cobrança: compromisso comum, ocupa para todas.
    IF COALESCE(ev->'extendedProperties'->'private'->>'giulia_reserva', '') <> '' THEN
      SELECT c.order_id, c.telefone, c.status, c.expira_em, c.usada_em, c.reserva_liberada_em
        INTO rv
        FROM sales_agent.cobrancas c
       WHERE c.order_id = ev->'extendedProperties'->'private'->>'giulia_reserva';
      IF NOT FOUND THEN
        pi := pi || (ini - make_interval(mins => intervalo + duracao));
        pf := pf || (fim + make_interval(mins => intervalo));
        CONTINUE;
      ELSIF rv.status = 'paga' AND rv.usada_em IS NOT NULL THEN
        NULL;  -- já é a consulta: segue como qualquer evento da Giulia
      ELSIF rv.reserva_liberada_em IS NULL
            AND ((rv.status = 'pendente' AND rv.expira_em > p_agora)
                 OR (rv.status = 'paga' AND rv.usada_em IS NULL)) THEN
        IF rv.telefone = p_telefone THEN
          IF ev->'start'->>'dateTime' IS NOT NULL THEN
            reservas := reservas || jsonb_build_object(
              'id',       ev->>'id',
              'order_id', rv.order_id,
              'inicio',   ini,
              'fmt',      sales_agent.fmt_data_hora(ini),
              'paga',     rv.status = 'paga',
              'ate',      CASE WHEN rv.status = 'pendente' THEN rv.expira_em END,
              'ate_fmt',  CASE WHEN rv.status = 'pendente' THEN sales_agent.fmt_data_hora(rv.expira_em) END);
          END IF;
          CONTINUE;
        END IF;
        pi := pi || (ini - make_interval(mins => intervalo + duracao));
        pf := pf || (fim + make_interval(mins => intervalo));
        CONTINUE;
      ELSE
        IF rv.status = 'pendente' AND rv.reserva_liberada_em IS NULL
           AND rv.telefone IS DISTINCT FROM p_telefone AND p_inicio IS NOT NULL
           AND p_inicio > ini - make_interval(mins => intervalo + duracao)
           AND p_inicio < fim + make_interval(mins => intervalo)
           AND NOT a_conferir @> to_jsonb(ARRAY[rv.order_id]) THEN
          a_conferir := a_conferir || to_jsonb(rv.order_id);
        END IF;
        CONTINUE;
      END IF;
    END IF;

    IF ev->'extendedProperties'->'private'->>'giulia_telefone' = p_telefone THEN
      IF ev->'start'->>'dateTime' IS NOT NULL THEN
        consultas := consultas || jsonb_build_object(
          'id',     ev->>'id',
          'inicio', ini,
          'fmt',    sales_agent.fmt_data_hora(ini),
          'futura', ini > p_agora,
          'resumo', ev->>'summary',
          'marcas', COALESCE(ev->'extendedProperties'->'private', '{}'::jsonb));
      END IF;
      CONTINUE;
    END IF;

    -- Um compromisso proíbe começar entre (início - folga - duração) e (fim + folga)
    pi := pi || (ini - make_interval(mins => intervalo + duracao));
    pf := pf || (fim + make_interval(mins => intervalo));
  END LOOP;

  -- Em ordem de data, sem repetir (o mesmo evento pode vir de duas buscas)
  SELECT COALESCE(jsonb_agg(u.c ORDER BY (u.c->>'inicio')::timestamptz), '[]'::jsonb)
    INTO consultas
    FROM (SELECT DISTINCT ON (COALESCE(c->>'id', c::text)) c
            FROM jsonb_array_elements(consultas) AS c
           ORDER BY COALESCE(c->>'id', c::text)) AS u;

  IF jsonb_array_length(blocos) = 0 THEN
    erro := COALESCE(erro, 'sem_expediente');
  END IF;

  -- A reserva da própria cliente, uma vez (o mesmo evento pode vir de duas buscas)
  SELECT COALESCE(jsonb_agg(u.r ORDER BY (u.r->>'inicio')::timestamptz), '[]'::jsonb)
    INTO reservas
    FROM (SELECT DISTINCT ON (r->>'id') r FROM jsonb_array_elements(reservas) AS r
           ORDER BY r->>'id') AS u;

  -- Só os compromissos, sem a antecedência: o horário que a própria cliente
  -- reservou é conferido assim (3.19)
  pi_ev := pi;
  pf_ev := pf;

  -- Antecedência mínima: nada antes de agora + N horas
  pi := pi || ((hoje - 1)::timestamp AT TIME ZONE tz);
  pf := pf || minimo;

  -- Sugestões (só quando não há horário pedido), nos primeiros dias com vaga.
  -- Até 3, no máximo 2 no mesmo dia e, no mesmo dia, de períodos diferentes
  -- (manhã, tarde, noite) e espaçadas pela duração + folga. Ordem de escolha:
  --   1. um horário de cada período, o mais cedo possível;
  --   2. o que faltar, no primeiro dia que ainda aceita, na hora mais distante
  --      das já escolhidas (evita três ofertas na mesma hora);
  --   3. se nada disso couber, o primeiro horário que as regras aceitarem.
  IF erro IS NULL AND p_inicio IS NULL THEN
    -- Com data de início pedida, a busca começa nela (a antecedência continua valendo)
    dia := GREATEST(hoje, COALESCE(f_ini, hoje));
    WHILE ((dia::timestamp AT TIME ZONE tz) <= limite) AND dias_vaga < max_dias LOOP
      EXIT WHEN f_data IS NOT NULL AND dia > f_data;
      IF (f_data IS NULL OR dia = f_data) AND (f_dow IS NULL OR EXTRACT(ISODOW FROM dia)::integer = f_dow) THEN
        achou := false;
        FOR f IN SELECT * FROM sales_agent.faixas_de_inicio(dia, blocos, duracao, pi, pf) LOOP
          t := GREATEST(f.inicio, inicio_sug);
          WHILE t <= f.fim LOOP
            SELECT p.codigo INTO per FROM sales_agent.periodos_do_dia() AS p
             WHERE (p.de IS NULL OR (t AT TIME ZONE tz)::time >= p.de)
               AND (p.ate IS NULL OR (t AT TIME ZONE tz)::time < p.ate);
            IF sales_agent.na_faixa((t AT TIME ZONE tz)::time, f_faixa, duracao) THEN
              c_t   := c_t || t;
              c_dia := c_dia || dia;
              c_per := c_per || per;
              achou := true;
            END IF;
            t := t + make_interval(mins => passo_sugestao);
          END LOOP;
        END LOOP;
        IF achou THEN
          dias_vaga := dias_vaga + 1;
        END IF;
      END IF;
      dia := dia + 1;
    END LOOP;
    n := COALESCE(array_length(c_t, 1), 0);

    -- Cada rodada escolhe um candidato e o acrescenta; o passo muda quando
    -- não sobra candidato para ele
    FOR passo IN 1 .. 3 LOOP
      WHILE qtd < max_sugestoes LOOP
        melhor := NULL;
        FOR i IN 1 .. n LOOP
          -- passos 1 e 3: o primeiro que servir; passo 2: o melhor do primeiro dia que aceita
          EXIT WHEN melhor IS NOT NULL AND (passo <> 2 OR c_dia[i] <> c_dia[melhor]);
          CONTINUE WHEN c_t[i] = ANY (s_t)
                     OR (passo = 1 AND c_per[i] = ANY (s_per))
                     -- Dia da semana pedido: um de cada período só na primeira
                     -- ocorrência com vaga; as seguintes entram em ordem, no passo 2
                     OR (passo = 1 AND semana AND c_dia[i] <> c_dia[1]);
          -- No mesmo dia: no máximo max_por_dia, de períodos diferentes e espaçadas
          CONTINUE WHEN (SELECT count(*) FROM unnest(s_dia) AS d WHERE d = c_dia[i]) >= max_por_dia
                     OR EXISTS (SELECT 1 FROM unnest(s_t, s_dia, s_per) AS s(t, d, p)
                                 WHERE s.d = c_dia[i]
                                   AND (s.p = c_per[i]
                                        OR abs(EXTRACT(EPOCH FROM c_t[i] - s.t)) < (duracao + intervalo) * 60));
          IF passo = 2 THEN
            -- distância, em hora do dia, até a escolhida mais próxima
            SELECT min(abs(EXTRACT(EPOCH FROM (c_t[i] AT TIME ZONE tz)::time - (x AT TIME ZONE tz)::time)))
              INTO dist FROM unnest(s_t) AS x;
            -- Dia da semana pedido: a mesma hora em outra semana vale (fica por
            -- último), para não pular uma semana com vaga
            CONTINUE WHEN dist IS NULL OR (dist = 0 AND NOT semana) OR (melhor IS NOT NULL AND dist <= melhor_d);
            melhor_d := dist;
          END IF;
          melhor := i;
        END LOOP;
        EXIT WHEN melhor IS NULL;
        s_t   := s_t || c_t[melhor];
        s_dia := s_dia || c_dia[melhor];
        s_per := s_per || c_per[melhor];
        qtd   := qtd + 1;
      END LOOP;
    END LOOP;

    SELECT COALESCE(jsonb_agg(jsonb_build_object('inicio', x, 'fmt', sales_agent.fmt_data_hora(x)) ORDER BY x), '[]'::jsonb)
      INTO sugestoes FROM unnest(s_t) AS x;

    -- Recorte pedido sem nenhum horário: a faixa não comporta a consulta, o
    -- expediente não tem esse dia ou essa faixa, a data fica fora da
    -- antecedência ou do prazo, ou está ocupado
    IF qtd = 0 AND (f_faixa IS NOT NULL OR f_dow IS NOT NULL OR f_data IS NOT NULL OR f_ini IS NOT NULL) THEN
      motivo := CASE
        WHEN f_faixa IS NOT NULL AND NOT sales_agent.faixa_permite(NULL, NULL, f_faixa, duracao) THEN 'faixa_curta'
        WHEN NOT EXISTS (
          SELECT 1
            FROM jsonb_array_elements(blocos) AS b
           WHERE (COALESCE(f_dow, EXTRACT(ISODOW FROM f_data)::integer) IS NULL
                  OR (b->>'dia')::integer = COALESCE(f_dow, EXTRACT(ISODOW FROM f_data)::integer))
             -- o bloco permite começar, dentro da faixa, entre o início dele e o fim menos a duração
             AND sales_agent.faixa_permite((EXTRACT(EPOCH FROM (b->>'inicio')::time) / 60)::integer,
                                           (EXTRACT(EPOCH FROM (b->>'fim')::time) / 60)::integer - duracao,
                                           f_faixa, duracao))
          THEN 'fora_do_expediente'
        WHEN f_data IS NOT NULL AND ((f_data + 1)::timestamp AT TIME ZONE tz) <= minimo THEN 'antecedencia'
        WHEN f_data IS NOT NULL AND (f_data::timestamp AT TIME ZONE tz) > limite THEN 'fora_do_prazo'
        WHEN f_ini IS NOT NULL AND (f_ini::timestamp AT TIME ZONE tz) > limite THEN 'fora_do_prazo'
        ELSE 'sem_vaga' END;
    END IF;
  END IF;

  -- Conferência do horário pedido, na ordem em que a Giulia explica a recusa
  IF p_inicio IS NOT NULL AND erro IS NULL THEN
    dia := (p_inicio AT TIME ZONE tz)::date;
    -- Horário que a própria cliente reservou com o PIX (3.19): a antecedência
    -- e o prazo valeram no momento da reserva e não são conferidos de novo.
    reservado := EXISTS (SELECT 1 FROM jsonb_array_elements(reservas) AS x
                          WHERE (x->>'inicio')::timestamptz = p_inicio);
    IF reservado THEN
      IF NOT EXISTS (SELECT 1 FROM sales_agent.faixas_de_inicio(dia, blocos, duracao, '{}', '{}') x
                      WHERE p_inicio BETWEEN x.inicio AND x.fim) THEN
        motivo := 'fora_do_expediente';
      ELSIF NOT EXISTS (SELECT 1 FROM sales_agent.faixas_de_inicio(dia, blocos, duracao, pi_ev, pf_ev) x
                         WHERE p_inicio BETWEEN x.inicio AND x.fim) THEN
        motivo := 'ocupado';
      END IF;
    ELSIF p_inicio < minimo THEN
      motivo := 'antecedencia';
    ELSIF p_inicio > limite THEN
      motivo := 'fora_do_prazo';
    ELSIF NOT EXISTS (SELECT 1 FROM sales_agent.faixas_de_inicio(dia, blocos, duracao, '{}', '{}') x
                      WHERE p_inicio BETWEEN x.inicio AND x.fim) THEN
      motivo := 'fora_do_expediente';
    ELSIF NOT EXISTS (SELECT 1 FROM sales_agent.faixas_de_inicio(dia, blocos, duracao, pi, pf) x
                      WHERE p_inicio BETWEEN x.inicio AND x.fim) THEN
      motivo := 'ocupado';
    END IF;
    livre := motivo IS NULL;
  END IF;

  RETURN jsonb_build_object(
    'erro',       erro,
    'sugestoes',  sugestoes,
    'consultas',  consultas,
    -- Reserva da própria cliente enquanto o PIX vale (3.19), se o horário
    -- pedido é o que ela reservou e as reservas vencidas de outras clientes
    -- no horário pedido com o PIX ainda pendente no banco
    'reservas',   reservas,
    'reservado',  reservado,
    'reservas_a_conferir', a_conferir,
    'livre',      livre,
    'motivo',     motivo,
    'inicio_fmt', CASE WHEN p_inicio IS NOT NULL THEN sales_agent.fmt_data_hora(p_inicio) END,
    'duracao_minutos', duracao,
    -- Último dia em que se pode marcar (prazo máximo), para a linha da fatos_e_etapa
    'ultimo_dia', ultimo);
END;
$function$
;

-- Nome do dia da semana, como a cliente ou a Giulia escreve, para o número
-- ISO (1 = segunda ... 7 = domingo). Aceita "quinta", "Quinta-feira",
-- "sábado", "sabado". Devolve NULL se não reconhecer.
CREATE OR REPLACE FUNCTION sales_agent.dia_iso(p_texto text)
 RETURNS integer
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT CASE split_part(split_part(translate(lower(btrim(COALESCE(p_texto, ''))), 'áàâãéêíóôõúç', 'aaaaeeiooouc'), '-', 1), ' ', 1)
    WHEN 'segunda' THEN 1 WHEN 'terca' THEN 2 WHEN 'quarta' THEN 3 WHEN 'quinta' THEN 4
    WHEN 'sexta' THEN 5 WHEN 'sabado' THEN 6 WHEN 'domingo' THEN 7
  END;
$function$
;

-- Data escrita como DD/MM (com ou sem ano): a próxima data com esse dia e mês,
-- a partir de hoje. NULL se não for uma data válida.
CREATE OR REPLACE FUNCTION sales_agent.proxima_data(p_texto text, p_hoje date)
 RETURNS date
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
DECLARE
  md text[];
  dt date;
BEGIN
  md := regexp_match(btrim(COALESCE(p_texto, '')), '^(\d{1,2})/(\d{1,2})(?:/\d{2,4})?$');
  IF md IS NULL THEN
    RETURN NULL;
  END IF;
  BEGIN
    dt := make_date(EXTRACT(YEAR FROM p_hoje)::integer, md[2]::integer, md[1]::integer);
    IF dt < p_hoje THEN
      dt := make_date(EXTRACT(YEAR FROM p_hoje)::integer + 1, md[2]::integer, md[1]::integer);
    END IF;
  EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
  END;
  RETURN dt;
END;
$function$
;

-- Quando ela pode ou prefere, atualizado pelo que ela disse nesta mensagem
-- (classificador). Regras:
-- - uma faixa nova (período ou par de períodos, hora de início, hora de
--   término, mais cedo ou mais tarde) substitui a anterior inteira; "qualquer"
--   no período (ou os três períodos), sem hora, limpa a faixa;
-- - hora dita sem "da manhã" ou "da tarde": hora_no_expediente;
-- - mais cedo e mais tarde contam a partir das horas do dia dos horários
--   oferecidos por último (p_ofertados); sem eles, nada muda;
-- - uma data de início nova (a partir de) substitui a anterior; "qualquer"
--   limpa; data além do prazo de marcação não fica; com uma data única pedida
--   na mensagem, a data de início não conta (mesma regra da agenda_horarios).
-- Devolve a preferência inteira: {"faixa": {...}, "a_partir": "AAAA-MM-DD"},
-- com as chaves que valem ({} = nenhuma). Não grava nada.
CREATE OR REPLACE FUNCTION sales_agent.preferencia_nova(p_anterior jsonb, p_classificacao jsonb, p_ofertados jsonb, p_agora timestamp with time zone DEFAULT now())
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
  tz constant text := 'America/Sao_Paulo';
  c     jsonb := CASE WHEN jsonb_typeof(p_classificacao) = 'object' THEN p_classificacao ELSE '{}'::jsonb END;
  pref  jsonb := CASE WHEN jsonb_typeof(p_anterior) = 'object' THEN p_anterior ELSE '{}'::jsonb END;
  per   text;
  pers  jsonb;
  n     integer := 0;
  hmin  time;
  hmax  time;
  aj    text;
  ref   time;
  hoje  date;
  ini   date;
BEGIN
  hoje := (p_agora AT TIME ZONE tz)::date;

  -- Período ou par de períodos: só nomes da periodos_do_dia, na ordem do dia
  per := translate(lower(btrim(COALESCE(c->>'periodo_pedido', ''))), 'ã', 'a');
  IF per <> '' AND NOT EXISTS (SELECT 1 FROM unnest(string_to_array(per, '_')) AS x
                                WHERE x NOT IN (SELECT nome FROM sales_agent.periodos_do_dia())) THEN
    SELECT jsonb_agg(p.nome ORDER BY p.codigo), count(*)
      INTO pers, n
      FROM sales_agent.periodos_do_dia() AS p
     WHERE p.nome = ANY (string_to_array(per, '_'));
  END IF;
  IF n = 3 THEN
    -- os três períodos: o mesmo que "qualquer"
    pers := NULL;
    per  := 'qualquer';
  END IF;

  hmin := sales_agent.hora_no_expediente(sales_agent.hora_do_texto(c->>'hora_inicio_minima'));
  hmax := sales_agent.hora_no_expediente(sales_agent.hora_do_texto(c->>'hora_termino_maxima'));

  aj := lower(btrim(COALESCE(c->>'ajuste_horario', '')));
  IF aj IN ('mais_cedo', 'mais_tarde') AND jsonb_typeof(p_ofertados) = 'array' THEN
    SELECT CASE WHEN aj = 'mais_cedo' THEN min(o.h) ELSE max(o.h) END
      INTO ref
      FROM (SELECT ((x #>> '{}')::timestamptz AT TIME ZONE tz)::time AS h
              FROM jsonb_array_elements(p_ofertados) AS x) AS o;
  END IF;

  IF pers IS NOT NULL OR hmin IS NOT NULL OR hmax IS NOT NULL OR ref IS NOT NULL THEN
    pref := pref || jsonb_build_object('faixa', jsonb_strip_nulls(jsonb_build_object(
      'periodos',      pers,
      'inicio_min',    to_char(hmin, 'HH24:MI'),
      'inicio_antes',  CASE WHEN aj = 'mais_cedo'  THEN to_char(ref, 'HH24:MI') END,
      'inicio_depois', CASE WHEN aj = 'mais_tarde' THEN to_char(ref, 'HH24:MI') END,
      'termino_max',   to_char(hmax, 'HH24:MI'))));
  ELSIF per = 'qualquer' THEN
    pref := pref - 'faixa';
  END IF;

  IF lower(btrim(COALESCE(c->>'a_partir_de', ''))) = 'qualquer' THEN
    pref := pref - 'a_partir';
  ELSIF sales_agent.proxima_data(btrim(COALESCE(c->>'dia_pedido', '')), hoje) IS NULL THEN
    ini := sales_agent.proxima_data(btrim(COALESCE(c->>'a_partir_de', '')), hoje);
    IF ini IS NOT NULL AND ini <= sales_agent.ultimo_dia_para_marcar(p_agora) THEN
      pref := pref || jsonb_build_object('a_partir', to_char(ini, 'YYYY-MM-DD'));
    END IF;
  END IF;

  RETURN pref;
END;
$function$
;

-- Grava o que o classificador achou na mensagem da cliente.
-- "nada" e vazio não são gravados: só sim, não e os tipos de objeção.
-- O horário pedido é conferido pela agenda_horarios com os eventos que o
-- workflow já buscou; só vira fato se estiver livre.
-- Quando ela pode ou prefere: a preferência anterior, atualizada pela
-- preferencia_nova, é gravada inteira quando muda (preferencia_horario).
CREATE OR REPLACE FUNCTION sales_agent.registrar_fatos_mensagem(p_telefone text, p_wamid text, p_classificacao jsonb, p_eventos jsonb, p_referral jsonb DEFAULT NULL::jsonb, p_agora timestamp with time zone DEFAULT now())
 RETURNS jsonb
 LANGUAGE plpgsql
AS $function$
DECLARE
  tz constant text := 'America/Sao_Paulo';
  c           jsonb := CASE WHEN jsonb_typeof(p_classificacao) = 'object' THEN p_classificacao ELSE '{}'::jsonb END;
  gravados    text[] := '{}';
  descartados text[] := '{}';
  campo       text;
  v           text;
  d_txt       text;
  h_txt       text;
  dia_txt     text;
  hoje        date;
  dt          date;
  hr          time;
  ini         timestamptz;
  dow         integer;
  r           jsonb;
  horario     jsonb;
  corte       timestamptz;
  pref_ant    jsonb;
  ofertados   jsonb;
  pref        jsonb;
BEGIN
  hoje := (p_agora AT TIME ZONE tz)::date;

  -- Campos de sim/não, objeção, nome informado e modalidade (3.19). Quem decide o que é válido
  -- é a regra da tabela (chk_fato_tipo_valor): o que ela recusar é descartado.
  FOREACH campo IN ARRAY ARRAY['problema_contado', 'decidiu', 'fora_do_perfil', 'conhece_trabalho', 'ja_fez_terapia', 'objecao', 'vai_pensar', 'nome_informado', 'modalidade'] LOOP
    v := lower(btrim(c->>campo));
    CONTINUE WHEN v IS NULL OR v = '' OR v = 'nada';
    BEGIN
      INSERT INTO sales_agent.fatos_conversa (telefone, tipo, valor, origem, wamid, criado_em)
      VALUES (p_telefone, campo, v, 'classificador', p_wamid, p_agora);
      gravados := gravados || campo;
    EXCEPTION WHEN check_violation THEN
      descartados := descartados || (campo || '=' || v);
    END;
  END LOOP;

  -- Quando ela pode ou prefere: a preferência anterior (depois do corte),
  -- atualizada pelo que ela disse nesta mensagem (preferencia_nova). Só grava
  -- se mudou; a nova é guardada inteira.
  corte := sales_agent.corte_dos_fatos(p_telefone, p_agora);
  SELECT detalhes INTO pref_ant FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'preferencia_horario' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;
  SELECT detalhes->'horarios' INTO ofertados FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'horarios_oferecidos' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;
  pref := sales_agent.preferencia_nova(COALESCE(pref_ant, '{}'::jsonb), c, ofertados, p_agora);
  IF pref IS DISTINCT FROM COALESCE(pref_ant, '{}'::jsonb) THEN
    INSERT INTO sales_agent.fatos_conversa (telefone, tipo, detalhes, origem, wamid, criado_em)
    VALUES (p_telefone, 'preferencia_horario', pref, 'classificador', p_wamid, p_agora);
    gravados := gravados || 'preferencia_horario'::text;
  END IF;

  -- Horário escolhido ou pedido
  d_txt   := btrim(COALESCE(c->>'horario_data', ''));
  h_txt   := lower(btrim(COALESCE(c->>'horario_hora', '')));
  dia_txt := btrim(COALESCE(c->>'horario_dia_semana', ''));
  IF d_txt <> '' AND h_txt <> '' THEN
    dt := sales_agent.proxima_data(d_txt, hoje);
    hr := sales_agent.hora_do_texto(h_txt);
    IF hr IS NULL THEN
      dt := NULL;
    END IF;

    IF dt IS NULL THEN
      horario := jsonb_build_object('resultado', 'invalido', 'data', d_txt, 'hora', h_txt);
    ELSE
      dow := sales_agent.dia_iso(dia_txt);
      ini := (dt + hr) AT TIME ZONE tz;
      IF dow IS NOT NULL AND dow <> EXTRACT(ISODOW FROM dt)::integer THEN
        -- O dia da semana citado não bate com a data: não grava (bug #25)
        horario := jsonb_build_object('resultado', 'dia_nao_bate', 'inicio', ini, 'fmt', sales_agent.fmt_data_hora(ini), 'dia_citado', dia_txt);
      ELSE
        r := sales_agent.agenda_horarios(p_eventos, p_telefone, ini, p_agora);
        IF r->>'erro' IS NOT NULL THEN
          horario := jsonb_build_object('resultado', 'erro_agenda', 'inicio', ini, 'fmt', r->>'inicio_fmt', 'erro', r->>'erro');
        ELSIF (r->>'livre')::boolean THEN
          INSERT INTO sales_agent.fatos_conversa (telefone, tipo, horario, origem, wamid, criado_em)
          VALUES (p_telefone, 'horario_escolhido', ini, 'classificador', p_wamid, p_agora);
          gravados := gravados || 'horario_escolhido'::text;
          horario := jsonb_build_object('resultado', 'livre', 'inicio', ini, 'fmt', r->>'inicio_fmt');
        ELSE
          horario := jsonb_build_object('resultado', 'indisponivel', 'inicio', ini, 'fmt', r->>'inicio_fmt', 'motivo', r->>'motivo');
        END IF;
      END IF;
    END IF;
  END IF;

  -- Origem do anúncio: o objeto referral da Meta, só na primeira mensagem
  -- depois do clique. Guarda só os identificadores.
  IF jsonb_typeof(p_referral) = 'object'
     AND (COALESCE(p_referral->>'ctwa_clid', '') <> '' OR COALESCE(p_referral->>'source_id', '') <> '')
     AND NOT EXISTS (SELECT 1 FROM sales_agent.fatos_conversa
                      WHERE telefone = p_telefone AND tipo = 'origem_anuncio' AND wamid IS NOT DISTINCT FROM p_wamid) THEN
    INSERT INTO sales_agent.fatos_conversa (telefone, tipo, detalhes, origem, wamid, criado_em)
    VALUES (p_telefone, 'origem_anuncio',
            jsonb_strip_nulls(jsonb_build_object(
              'ctwa_clid',   NULLIF(p_referral->>'ctwa_clid', ''),
              'source_id',   NULLIF(p_referral->>'source_id', ''),
              'source_type', NULLIF(p_referral->>'source_type', ''),
              'source_url',  NULLIF(p_referral->>'source_url', ''))),
            'meta', p_wamid, p_agora);
    gravados := gravados || 'origem_anuncio'::text;
  END IF;

  RETURN jsonb_build_object('gravados', to_jsonb(gravados), 'descartados', to_jsonb(descartados), 'horario', horario);
END;
$function$
;

-- Caso de um nome contra o gênero atendido pela terapeuta. Regra única, usada
-- pela situacao_da_conversa e pela fatos_e_etapa.
CREATE OR REPLACE FUNCTION sales_agent.caso_do_nome(p_genero_atendido text, p_genero_nome text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  -- Regra única, para o nome informado e para o nome do perfil do WhatsApp:
  -- "fora" quando o nome é do gênero que a terapeuta não atende, "dois" quando
  -- serve para os dois e a terapeuta atende um gênero só; senão, NULL.
  SELECT CASE p_genero_atendido
           WHEN 'mulheres' THEN CASE p_genero_nome WHEN 'masculino' THEN 'fora' WHEN 'ambos' THEN 'dois' END
           WHEN 'homens'   THEN CASE p_genero_nome WHEN 'feminino'  THEN 'fora' WHEN 'ambos' THEN 'dois' END
         END
$function$
;

-- Calcula a etapa a partir dos fatos, do banco e da agenda, e monta as linhas
-- de fatos da SITUACAO_DA_CLIENTE. Não grava nada.
-- Ordem fixa: a primeira condição que valer decide a etapa.
CREATE OR REPLACE FUNCTION sales_agent.situacao_da_conversa(p_telefone text, p_eventos jsonb, p_agora timestamp with time zone DEFAULT now())
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
  tz constant text := 'America/Sao_Paulo';
  cfg          record;
  valor_atual  numeric;
  corte        timestamptz;
  ag           jsonb;
  tem_consulta boolean;
  sinal_livre  boolean;
  pix_prazo    timestamptz;
  fora         text;
  oferta_em    timestamptz;
  problema_em  timestamptz;
  problema_1   timestamptz;
  valores_ok   boolean;
  dec_valor    text;
  dec_em       timestamptz;
  nao_em       timestamptz;
  oferta_antes boolean := false;
  h_ini        timestamptz;
  h_em         timestamptz;
  h_ok         boolean := false;
  h_livre      boolean;
  h_ag         jsonb;
  h_res        jsonb;
  reserva      jsonb;
  obj          text;
  pensar_em    timestamptz;
  hesita_em    timestamptz;
  hesitou      boolean := false;
  nome_v       text;
  perfil_conf  boolean := false;
  perfil_caso  text;
  pref         jsonb;
  pref_em      timestamptz;
  etapa        text;
  primeira     boolean;
  linhas       text[] := '{}';
  ambas        boolean;
  modal        text;
  pix_sem_res  jsonb;
  conhece      text;
  direta       boolean := false;
  respostas    integer;
BEGIN
  SELECT * INTO cfg FROM sales_agent.business_config_runtime LIMIT 1;
  valor_atual := cfg.consulta_total_centavos / 100.0;

  -- Fatos anteriores ao corte não contam (continuam no registro):
  -- o último sinal usado encerra a venda anterior; e uma decisão com mais
  -- de validade_fatos_dias já não é atual.
  corte := sales_agent.corte_dos_fatos(p_telefone, p_agora);

  -- Agenda: consultas futuras da cliente
  ag := sales_agent.agenda_horarios(p_eventos, p_telefone, NULL, p_agora);
  tem_consulta := EXISTS (SELECT 1 FROM jsonb_array_elements(COALESCE(ag->'consultas', '[]'::jsonb)) x
                           WHERE (x->>'futura')::boolean);

  -- Banco: sinal pago e não usado (mesma condição do nó Ler Situação) e PIX
  -- pendente ainda no prazo (o contrário exato da condição da marcar_expirada)
  sinal_livre := EXISTS (SELECT 1 FROM sales_agent.cobrancas
                          WHERE telefone = p_telefone AND status = 'paga' AND usada_em IS NULL);
  pix_prazo := (SELECT max(expira_em) FROM sales_agent.cobrancas
                 WHERE telefone = p_telefone AND status = 'pendente' AND expira_em > p_agora);

  -- Fatos vigentes (depois do corte); de cada tipo, vale o mais recente
  SELECT valor INTO fora FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'fora_do_perfil' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;

  -- "Valores informados" só vale se o valor for o atual (preço sempre o atual).
  -- Devolvido também em valores_informados: a trava da cobrança lê daqui.
  valores_ok := EXISTS (SELECT 1 FROM sales_agent.fatos_conversa
                         WHERE telefone = p_telefone AND tipo = 'valores_informados' AND criado_em > corte
                           AND valor_consulta = valor_atual);
  SELECT max(criado_em) INTO oferta_em FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND criado_em > corte
     AND ((tipo = 'valores_informados' AND valor_consulta = valor_atual) OR tipo = 'horarios_oferecidos');
  SELECT max(criado_em), min(criado_em) INTO problema_em, problema_1 FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'problema_contado' AND criado_em > corte;

  SELECT valor, criado_em INTO dec_valor, dec_em FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'decidiu' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;
  SELECT max(criado_em) INTO nao_em FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'decidiu' AND valor = 'nao' AND criado_em > corte;
  IF dec_valor = 'sim' THEN
    oferta_antes := EXISTS (SELECT 1 FROM sales_agent.fatos_conversa
                             WHERE telefone = p_telefone AND criado_em > corte AND criado_em < dec_em
                               AND ((tipo = 'valores_informados' AND valor_consulta = valor_atual) OR tipo = 'horarios_oferecidos'));
  END IF;

  -- Quantas vezes a Giulia já respondeu nesta conversa: cada resposta traz no
  -- máximo uma pergunta, então é também o limite de perguntas antes da oferta.
  -- O histórico não tem data, e o registro das conferências não some quando o
  -- histórico é apagado: vale o menor dos dois (falas da terapeuta e chamadas
  -- de ferramenta não contam; as duas tentativas da mesma resposta são uma).
  respostas := LEAST(
    (SELECT count(*) FROM sales_agent.n8n_chat_histories
      WHERE session_id = p_telefone
        AND message->>'type' = 'ai'
        AND jsonb_typeof(message->'content') = 'string'
        AND message->>'content' <> ''
        AND COALESCE(message->'additional_kwargs'->>'sender', '') <> 'therapist'),
    (SELECT count(DISTINCT COALESCE(wamid, execucao, id::text)) FROM sales_agent.conferencias_resposta
      WHERE telefone = p_telefone AND acao <> 'refazer'
        AND criado_em > corte AND criado_em < p_agora));

  -- Oferta direta (sem mais perguntas de qualificação), quando vale uma:
  -- · ela quer marcar e já conhece o trabalho, já contou o problema ou já
  --   recebeu uma resposta (a única pergunta de quem quer marcar);
  -- · contou o problema numa mensagem anterior: já recebeu a pergunta seguinte
  --   (o fato desta mensagem tem criado_em = p_agora e ainda qualifica);
  -- · contou o problema e já tinha recebido valores ou horários;
  -- · a Giulia já respondeu duas vezes: no máximo duas perguntas.
  -- Só conhecer o trabalho não basta.
  SELECT valor INTO conhece FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'conhece_trabalho' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;
  direta := respostas >= 2
            OR (dec_valor IS NOT DISTINCT FROM 'sim'
                AND (conhece IS NOT DISTINCT FROM 'sim' OR problema_em IS NOT NULL OR respostas >= 1))
            OR COALESCE(problema_1 < p_agora, false)
            OR (problema_em IS NOT NULL AND oferta_em IS NOT NULL);

  -- Horário escolhido: o mais recente, ainda no futuro e sem desistência depois
  SELECT horario, criado_em INTO h_ini, h_em FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'horario_escolhido' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;
  h_ok := h_ini IS NOT NULL AND h_ini > p_agora AND (nao_em IS NULL OR h_em > nao_em);
  IF h_ok THEN
    h_ag := sales_agent.agenda_horarios(p_eventos, p_telefone, h_ini, p_agora);
    h_livre := COALESCE((h_ag->>'livre')::boolean, false);
    -- A reserva do horário escolhido, se ele é o que ela reservou (3.19)
    IF (h_ag->>'reservado')::boolean THEN
      SELECT x INTO h_res FROM jsonb_array_elements(h_ag->'reservas') AS x
       WHERE (x->>'inicio')::timestamptz = h_ini LIMIT 1;
    END IF;
  END IF;
  -- A reserva vigente da cliente, em qualquer horário (3.19)
  reserva := ag->'reservas'->0;
  -- PIX pendente, no prazo, sem reserva (gerado antes de ela escolher o
  -- horário): a entrada da mensagem cria a reserva quando ela escolhe (3.19)
  IF reserva IS NULL THEN
    SELECT jsonb_build_object('order_id', order_id, 'expira_em', expira_em,
                              'ate_fmt', sales_agent.fmt_data_hora(expira_em))
      INTO pix_sem_res
      FROM sales_agent.cobrancas
     WHERE telefone = p_telefone AND status = 'pendente' AND expira_em > p_agora
       AND reserva_evento_id IS NULL
     ORDER BY criada_em DESC
     LIMIT 1;
  END IF;

  -- Modalidade (3.19, parte 5): a terapeuta atende as duas, vale a que a
  -- cliente disse por último (fato modalidade); atende uma só, é essa.
  ambas := cfg.atende_online IS TRUE AND cfg.atende_presencial IS TRUE;
  IF ambas OR (cfg.atende_online IS NOT TRUE AND cfg.atende_presencial IS NOT TRUE) THEN
    SELECT valor INTO modal FROM sales_agent.fatos_conversa
     WHERE telefone = p_telefone AND tipo = 'modalidade' AND criado_em > corte
     ORDER BY criado_em DESC, id DESC LIMIT 1;
  ELSIF cfg.atende_online IS TRUE THEN
    modal := 'online';
  ELSE
    modal := 'presencial';
  END IF;

  -- Hesitação depois do compromisso: "vou pensar" ou objeção mais recente que
  -- a última decisão ou que o horário escolhido. Ela volta a decidir, então
  -- sai do Fechamento até decidir de novo. Na mesma mensagem, não conta.
  SELECT max(criado_em) INTO hesita_em FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo IN ('vai_pensar', 'objecao') AND criado_em > corte;
  hesitou := hesita_em > GREATEST(CASE WHEN dec_valor = 'sim' THEN dec_em END,
                                  CASE WHEN h_ok THEN h_em END);

  -- Perfil a confirmar: a terapeuta atende um gênero só (genero_atendido), o
  -- último nome de quem vai à consulta é do outro gênero ou serve para os dois
  -- (classificador), e a conversa não tem confirmação de que a consulta é para
  -- alguém no perfil (fora_do_perfil = nao, antes ou depois do nome). Fora do
  -- perfil confirmado já é outra etapa. Atende todos: não há o que confirmar
  -- pelo nome. Lido pela trava da cobrança.
  SELECT valor INTO nome_v FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'nome_informado' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;
  -- O caso do nome vem da caso_do_nome, a mesma regra usada para o nome do
  -- perfil do WhatsApp: "dois" (o nome serve para os dois) ou "fora" (o nome
  -- é do gênero não atendido); a montagem do prompt escolhe o texto pelo caso
  perfil_caso := sales_agent.caso_do_nome(cfg.genero_atendido, nome_v);
  perfil_conf := perfil_caso IS NOT NULL AND fora IS DISTINCT FROM 'nao' AND fora IS DISTINCT FROM 'sim';
  IF NOT perfil_conf THEN
    perfil_caso := NULL;
  END IF;

  -- A etapa: banco e agenda antes da conversa
  IF fora = 'sim' THEN
    etapa := 'fora_do_perfil';
  ELSIF tem_consulta THEN
    etapa := 'agendada';
  ELSIF sinal_livre THEN
    etapa := 'pago_sem_consulta';
  ELSIF pix_prazo IS NOT NULL THEN
    etapa := 'aguardando_pagamento';
  ELSIF (h_ok OR (dec_valor = 'sim' AND oferta_antes)) AND hesitou IS NOT TRUE THEN
    etapa := 'fechamento';
  ELSIF direta THEN
    etapa := 'oferta';
  ELSIF problema_em IS NOT NULL AND (oferta_em IS NULL OR problema_em > oferta_em) THEN
    etapa := 'qualificacao';
  ELSIF oferta_em IS NOT NULL THEN
    etapa := 'oferta';
  ELSE
    etapa := 'chegada';
  END IF;

  -- Primeira resposta: a Giulia ainda não respondeu nesta conversa
  -- (falas da terapeuta não contam)
  primeira := NOT EXISTS (
    SELECT 1 FROM sales_agent.n8n_chat_histories
     WHERE session_id = p_telefone
       AND message->>'type' = 'ai'
       AND COALESCE(message->>'content', '') <> ''
       AND COALESCE(message->'additional_kwargs'->>'sender', '') <> 'therapist');

  -- Linhas da SITUACAO_DA_CLIENTE (só as que se aplicam). Só informam fatos:
  -- o que a Giulia faz com eles está no prompt.
  IF sinal_livre THEN
    linhas := linhas || 'Sinal: pago, ainda não usado.'::text;
  ELSIF pix_prazo IS NOT NULL THEN
    linhas := linhas || ('Sinal: PIX enviado, vale até ' || sales_agent.fmt_data_hora(pix_prazo) || '.');
  END IF;

  IF etapa IN ('chegada', 'qualificacao', 'oferta', 'fechamento') THEN
    linhas := linhas || ('Valores da consulta: '
                         || CASE WHEN valores_ok THEN 'já informados nesta conversa.' ELSE 'ainda não informados nesta conversa.' END);
  END IF;

  -- Reservado ou não (3.19): o horário só fica reservado quando o PIX é gerado
  IF h_ok THEN
    linhas := linhas || ('Horário escolhido: ' || sales_agent.fmt_data_hora(h_ini)
                         || CASE WHEN h_res IS NOT NULL AND (h_res->>'paga')::boolean
                                   THEN ' — reservado para ela (sinal pago).'
                                 WHEN h_res IS NOT NULL
                                   THEN ' — reservado para ela até ' || (h_res->>'ate_fmt') || '.'
                                 WHEN NOT h_livre
                                   THEN ' — não está mais livre (conferido agora).'
                                 WHEN sinal_livre
                                   THEN ' — livre (conferido agora).'
                                 WHEN pix_prazo IS NULL
                                   THEN ' — livre (conferido agora), ainda não reservado: fica reservado quando o PIX for gerado.'
                                 ELSE ' — livre (conferido agora), ainda não reservado.' END
                         -- Modalidade (3.19, parte 5): só quando a terapeuta atende as duas
                         -- e o horário ainda vale para ela
                         || CASE WHEN NOT ambas OR (h_res IS NULL AND NOT h_livre) THEN ''
                                 WHEN modal IS NULL
                                   THEN ' Modalidade ainda não escolhida: pergunte se ela prefere online ou presencial, sem segurar o PIX por isso (a modalidade não é necessária para gerar o PIX).'
                                 ELSE ' Modalidade: ' || modal || '.' END);
  END IF;

  IF perfil_conf AND etapa IN ('chegada', 'qualificacao', 'oferta', 'fechamento') THEN
    linhas := linhas || ('Perfil atendido: ainda não confirmado nesta conversa (o nome de quem vai à consulta '
                         || CASE nome_v WHEN 'masculino' THEN 'é de homem' WHEN 'feminino' THEN 'é de mulher'
                                        ELSE 'pode ser de homem ou de mulher' END || ').');
  END IF;

  IF etapa = 'fora_do_perfil' THEN
    linhas := linhas || 'Perfil atendido: a conversa confirmou que a consulta é para alguém fora do perfil atendido.'::text;
  END IF;

  SELECT valor INTO obj FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'objecao' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;
  IF obj IS NOT NULL THEN
    linhas := linhas || ('Objeção já levantada: '
                         || CASE obj WHEN 'preco' THEN 'preço' WHEN 'tempo' THEN 'tempo'
                                     WHEN 'outra_pessoa' THEN 'a consulta é para outra pessoa'
                                     WHEN 'duvida_terapia' THEN 'dúvida sobre a terapia'
                                     ELSE 'outro motivo' END || '.');
  END IF;

  SELECT max(criado_em) INTO pensar_em FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'vai_pensar' AND criado_em > corte;
  IF pensar_em IS NOT NULL AND (dec_em IS NULL OR pensar_em > dec_em) THEN
    linhas := linhas || ('Disse que ia pensar, em ' || to_char(pensar_em AT TIME ZONE tz, 'DD/MM') || '.');
  END IF;

  -- Quando ela pode ou prefere (preferência de horário), a mais recente, com
  -- a data em que foi dita (lida pela fatos_e_etapa)
  SELECT detalhes, criado_em INTO pref, pref_em FROM sales_agent.fatos_conversa
   WHERE telefone = p_telefone AND tipo = 'preferencia_horario' AND criado_em > corte
   ORDER BY criado_em DESC, id DESC LIMIT 1;

  RETURN jsonb_build_object('etapa', etapa, 'primeira_resposta', primeira, 'linhas', to_jsonb(linhas),
                            'valores_informados', valores_ok, 'perfil_a_confirmar', perfil_conf,
                            'perfil_caso', perfil_caso,
                            -- Chega de perguntas: a montagem do prompt na Oferta
                            -- deixa de fora a qualificação. ja_conhece: na
                            -- Qualificação, a pergunta de quem já conhece
                            'oferta_direta', direta,
                            'ja_conhece', conhece IS NOT DISTINCT FROM 'sim',
                            -- O horário escolhido vigente (o da linha), lido pela entrada
                            -- interna: a Verificar Horário diz se a Giulia conferiu o horário
                            -- que a cliente escolheu. E se a conversa já teve horários
                            -- oferecidos, lido pela montagem do prompt na Oferta.
                            'horario_escolhido', CASE WHEN h_ok THEN h_ini END,
                            -- A reserva vigente da cliente (3.19), lida pela entrada
                            -- interna para mover a reserva quando ela troca de horário
                            'reserva', reserva,
                            -- PIX pendente sem reserva e a modalidade (3.19, parte 5),
                            -- lidos pela entrada da mensagem e pela entrada interna
                            'pix_sem_reserva', pix_sem_res,
                            'modalidade', modal,
                            'horarios_ja_oferecidos', EXISTS (SELECT 1 FROM sales_agent.fatos_conversa
                                                               WHERE telefone = p_telefone AND tipo = 'horarios_oferecidos'
                                                                 AND criado_em > corte),
                            'preferencia', CASE WHEN pref IS NOT NULL AND pref <> '{}'::jsonb
                                                THEN pref || jsonb_build_object('dita_em', to_char(pref_em AT TIME ZONE tz, 'YYYY-MM-DD')) END);
END;
$function$
;

-- Até 28/10/2026 a fmt_motivo tinha 1 parâmetro. Em projeto que já tem a
-- versão antiga, ela é removida: as duas juntas deixariam ambígua a chamada
-- com 1 argumento.
DROP FUNCTION IF EXISTS sales_agent.fmt_motivo(text);

-- Motivo de um horário não estar disponível, por extenso, para o prompt.
-- A antecedência não tem texto (NULL): a cliente ouve só que não há horário,
-- sem o motivo (decisão de 11/11/2026); quem chama tira o parêntese.
CREATE OR REPLACE FUNCTION sales_agent.fmt_motivo(p_motivo text, p_duracao integer DEFAULT NULL::integer)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT CASE p_motivo
    -- Antecedência: sem texto (NULL). A cliente ouve só que não há horário,
    -- sem o motivo (decisão de 11/11/2026); as linhas tiram o parêntese.
    WHEN 'antecedencia'       THEN NULL
    WHEN 'fora_do_prazo'      THEN 'fica além do prazo máximo para marcar'
    WHEN 'fora_do_expediente' THEN 'fora do horário de atendimento'
    WHEN 'sem_vaga'           THEN 'tudo ocupado'
    WHEN 'faixa_curta'        THEN CASE WHEN p_duracao IS NULL THEN 'a consulta não cabe nessa faixa'
                                        ELSE 'a consulta dura ' || sales_agent.fmt_duracao(p_duracao) || ' e não cabe nessa faixa' END
    ELSE 'ocupado' END;
$function$
;

-- Sugestões de horário uma por linha, para HORARIOS_DISPONIVEIS.
CREATE OR REPLACE FUNCTION sales_agent.fmt_sugestoes(p_sugestoes jsonb)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT string_agg(s->>'fmt', E'\n' ORDER BY n)
    FROM jsonb_array_elements(COALESCE(p_sugestoes, '[]'::jsonb)) WITH ORDINALITY AS x(s, n)
$function$
;

-- Até 11/11/2026 a falou_de_horarios tinha 3 parâmetros. Em projeto que já
-- tem a versão antiga, ela é removida: as duas juntas deixariam ambígua a
-- chamada com 3 argumentos.
DROP FUNCTION IF EXISTS sales_agent.falou_de_horarios(jsonb, jsonb, text);

-- Nesta mensagem, a cliente falou de quando pode fazer a consulta? Lê o
-- classificador e o registro desta mensagem (registrar_fatos_mensagem). No
-- Fechamento, quando ela só disse quando pode ou prefere, conta só sem
-- horário escolhido ou quando o horário escolhido não fica dentro disso
-- (p_escolhido_cabe, calculado pela fatos_e_etapa); se fica, é a confirmação.
-- Usada pela fatos_e_etapa, para a montagem do prompt (fase D1).
CREATE OR REPLACE FUNCTION sales_agent.falou_de_horarios(p_classificacao jsonb, p_registro jsonb, p_etapa text, p_escolhido_cabe boolean DEFAULT NULL::boolean)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
AS $function$
  -- Nesta mensagem, ela falou de quando pode fazer a consulta? Pelo
  -- classificador e pelo registro desta mensagem (registrar_fatos_mensagem).
  WITH c AS (
    SELECT CASE WHEN jsonb_typeof(p_classificacao) = 'object' THEN p_classificacao ELSE '{}'::jsonb END AS c
  )
  SELECT CASE
    WHEN p_etapa = 'fora_do_perfil' THEN false
    -- Hora exata livre, dia da semana que não bate com a data ou agenda com
    -- erro: a resposta é sobre aquele horário, não sobre a lista
    WHEN p_registro->'horario'->>'resultado' IN ('livre', 'dia_nao_bate', 'erro_agenda') THEN false
    -- Hora exata que não está livre
    WHEN p_registro->'horario'->>'resultado' = 'indisponivel' THEN true
    -- Pedido de horários: perguntou pelos horários, pediu mais cedo ou mais
    -- tarde, um dia, ou a partir de uma data. Vale em qualquer etapa.
    WHEN c->>'pediu_horarios' = 'sim'
      OR c->>'ajuste_horario' IN ('mais_cedo', 'mais_tarde')
      OR btrim(COALESCE(c->>'dia_pedido', '')) ~ '^\d{1,2}/\d{1,2}'
      OR sales_agent.dia_iso(c->>'dia_pedido') IS NOT NULL
      OR btrim(COALESCE(c->>'a_partir_de', '')) ~ '^\d{1,2}/\d{1,2}' THEN true
    -- Quando ela pode ou prefere (período, hora de início ou de término,
    -- "qualquer"): antes da decisão. No Fechamento, só sem horário
    -- escolhido ou quando o horário escolhido não fica dentro de quando ela
    -- pode ou prefere agora (p_escolhido_cabe, da fatos_e_etapa); se fica,
    -- é a confirmação do horário escolhido.
    WHEN p_etapa IN ('chegada', 'qualificacao', 'oferta')
      OR (p_etapa = 'fechamento' AND p_escolhido_cabe IS NOT TRUE) THEN
         COALESCE(c->>'periodo_pedido', 'nada') NOT IN ('', 'nada')
      OR btrim(COALESCE(c->>'hora_inicio_minima', '')) <> ''
      OR btrim(COALESCE(c->>'hora_termino_maxima', '')) <> ''
      OR btrim(COALESCE(c->>'a_partir_de', '')) <> ''
      OR COALESCE(p_registro->'gravados', '[]'::jsonb) ? 'preferencia_horario'
    ELSE false
  END
  FROM c
$function$
;

-- Chamada única do n8n antes da Giulia responder: grava os fatos da mensagem
-- e devolve a etapa e as linhas de fatos para o prompt. Os horários saem da
-- agenda_horarios dentro de quando ela pode ou prefere (preferência de
-- horário); com período, faixa ou dia pedido, devolve também os horários
-- livres desse recorte (horarios_pedidos). Devolve falou_de_horarios, lido
-- pela montagem do prompt. A antecedência nunca vai como motivo: a cliente
-- ouve só que não há horário.
CREATE OR REPLACE FUNCTION sales_agent.fatos_e_etapa(p_telefone text, p_wamid text, p_classificacao jsonb, p_eventos jsonb, p_referral jsonb DEFAULT NULL::jsonb, p_agora timestamp with time zone DEFAULT now())
 RETURNS jsonb
 LANGUAGE plpgsql
AS $function$
DECLARE
  tz constant text := 'America/Sao_Paulo';
  reg     jsonb;
  sit     jsonb;
  h       jsonb;
  h_local timestamp;
  d_cit   integer;
  d_alt   date;
  hoje    date;
  linhas  jsonb;
  c       jsonb;
  dia_txt text;
  f_data  date;
  f_dow   integer;
  f_ini   date;
  ultimo  date;
  dur     integer;
  pref    jsonb;
  faixa   jsonb;
  p_ini   date;
  agp     jsonb;
  ag      jsonb;
  ag2     jsonb;
  recorte text;
  pedidos jsonb;
  genero  text;
  esc     timestamptz;
  cabe    boolean;
  d_prox  date;
  pulados text;
  wpp_fora boolean := false;
BEGIN
  reg := sales_agent.registrar_fatos_mensagem(p_telefone, p_wamid, p_classificacao, p_eventos, p_referral, p_agora);
  sit := sales_agent.situacao_da_conversa(p_telefone, p_eventos, p_agora);
  linhas := sit->'linhas';

  -- Horário pedido nesta mensagem que não virou fato: a linha só informa o
  -- motivo. O que a Giulia faz com isso está no prompt.
  h := reg->'horario';
  IF h->>'resultado' = 'indisponivel' THEN
    linhas := linhas || to_jsonb('Horário pedido nesta mensagem: ' || (h->>'fmt') || ' — não disponível (conferido agora)'
      || COALESCE(': ' || sales_agent.fmt_motivo(h->>'motivo'), '') || '.');
  ELSIF h->>'resultado' = 'dia_nao_bate' THEN
    -- O dia da semana que ela disse não combina com a data (bug #25): o dia
    -- citado sai pelo nome padrão (dia_iso + fmt_dias), nunca pelo texto livre.
    -- A linha traz também a data desse dia da semana mais próxima da data dita
    -- (até 3 dias antes ou depois), para a Giulia não fazer conta de data. Se
    -- essa data for hoje ou já tiver passado, vai a próxima a partir de amanhã.
    h_local := (h->>'inicio')::timestamptz AT TIME ZONE tz;
    hoje    := (p_agora AT TIME ZONE tz)::date;
    d_cit   := sales_agent.dia_iso(h->>'dia_citado');
    d_alt   := h_local::date + ((((d_cit - EXTRACT(ISODOW FROM h_local)::integer + 3) % 7) + 7) % 7 - 3);
    linhas := linhas || to_jsonb('Horário pedido nesta mensagem: '
      || sales_agent.fmt_dias(ARRAY[d_cit])
      || ', ' || to_char(h_local, 'DD/MM') || ' às ' || sales_agent.fmt_hora(h_local::time)
      || ' — o dia da semana não bate com a data: ' || to_char(h_local, 'DD/MM') || ' é '
      || sales_agent.fmt_dias(ARRAY[EXTRACT(ISODOW FROM h_local)::integer]) || '; '
      || CASE WHEN d_alt > hoje
           THEN CASE WHEN d_cit >= 6 THEN 'o ' ELSE 'a ' END || sales_agent.fmt_dias(ARRAY[d_cit])
                || CASE WHEN d_cit >= 6 THEN ' mais próximo' ELSE ' mais próxima' END
                || ' dessa data é ' || to_char(d_alt, 'DD/MM')
           ELSE CASE WHEN d_cit >= 6 THEN 'o próximo ' ELSE 'a próxima ' END || sales_agent.fmt_dias(ARRAY[d_cit])
                || ' é ' || to_char(d_alt + 7, 'DD/MM')
         END || '.');
  END IF;

  -- Quando ela pode ou prefere (preferência guardada pela
  -- registrar_fatos_mensagem, já com esta mensagem) e o que ela perguntou nesta
  -- mensagem: uma data, um dia da semana, ou um "a partir de" além do prazo, que
  -- não fica guardado. Os horários livres saem da mesma agenda_horarios, dentro
  -- da preferência. Havendo, vão para HORARIOS_DISPONIVEIS no lugar das
  -- sugestões gerais (horarios_pedidos). As linhas só informam fatos.
  c := CASE WHEN jsonb_typeof(p_classificacao) = 'object' THEN p_classificacao ELSE '{}'::jsonb END;
  hoje   := (p_agora AT TIME ZONE tz)::date;
  ultimo := sales_agent.ultimo_dia_para_marcar(p_agora);
  SELECT duracao_consulta_minutos INTO dur FROM sales_agent.business_config_runtime LIMIT 1;
  pref   := sit->'preferencia';
  faixa  := NULLIF(pref->'faixa', '{}'::jsonb);
  -- data de início que já chegou não muda nada
  p_ini  := NULLIF(GREATEST((pref->>'a_partir')::date, hoje), hoje);
  dia_txt := btrim(COALESCE(c->>'dia_pedido', ''));
  f_data  := sales_agent.proxima_data(dia_txt, hoje);
  f_dow   := CASE WHEN f_data IS NULL THEN sales_agent.dia_iso(dia_txt) END;
  -- A partir de uma data, sem data única pedida: dentro do prazo, ela já está
  -- na preferência; além do prazo, vale só nesta mensagem
  f_ini   := CASE WHEN f_data IS NULL
                  THEN sales_agent.proxima_data(btrim(COALESCE(c->>'a_partir_de', '')), hoje) END;
  IF f_ini <= ultimo THEN
    f_ini := NULL;
  END IF;

  -- Preferência: a linha, com a data em que foi dita, e os horários livres dentro dela
  IF faixa IS NOT NULL OR p_ini IS NOT NULL THEN
    agp := sales_agent.agenda_horarios(p_eventos, p_telefone, NULL, p_agora,
             jsonb_strip_nulls(jsonb_build_object('faixa', faixa, 'a_partir', p_ini)));
    -- A linha diz que esta preferência substitui o que ela disse antes: no
    -- histórico ficam as anteriores, e a Giulia as somava (29/10)
    linhas := linhas || to_jsonb('Quando ela pode ou prefere (atualizado em ' || to_char((pref->>'dita_em')::date, 'DD/MM')
      || '; vale no lugar do que ela disse antes): '
      || concat_ws(', ',
           CASE WHEN p_ini IS NOT NULL THEN 'a partir de ' || to_char(p_ini, 'DD/MM')
                || ' (' || sales_agent.fmt_dias(ARRAY[EXTRACT(ISODOW FROM p_ini)::integer]) || ')' END,
           sales_agent.fmt_faixa(faixa, dur))
      || CASE WHEN agp->>'erro' IS NULL AND jsonb_array_length(agp->'sugestoes') = 0
              THEN ' — nenhum disponível' || COALESCE(' (' || sales_agent.fmt_motivo(agp->>'motivo', dur) || ')', '') ELSE '' END
      || '.');
  END IF;

  -- Horário escolhido: fica dentro de quando ela pode ou prefere agora (faixa
  -- e data de início)? NULL sem horário escolhido. No Fechamento, decide se
  -- ela falou de horários (falou_de_horarios) e, quando o que ela pode ou
  -- prefere mudou nesta mensagem, vira linha (rodada de 06/11, execução 6890)
  esc := (sit->>'horario_escolhido')::timestamptz;
  IF esc IS NOT NULL THEN
    cabe := sales_agent.na_faixa((esc AT TIME ZONE tz)::time, faixa, dur)
            AND (p_ini IS NULL OR (esc AT TIME ZONE tz)::date >= p_ini);
    IF sit->>'etapa' = 'fechamento' AND COALESCE(reg->'gravados', '[]'::jsonb) ? 'preferencia_horario' THEN
      linhas := linhas || to_jsonb('O horário escolhido ' || CASE WHEN cabe THEN 'fica' ELSE 'não fica' END
        || ' dentro de quando ela pode ou prefere.');
    END IF;
  END IF;

  -- O que ela perguntou nesta mensagem (sem hora exata livre), dentro da preferência
  IF (f_data IS NOT NULL OR f_dow IS NOT NULL OR f_ini IS NOT NULL)
     AND COALESCE(h->>'resultado', '') <> 'livre' THEN
    ag := sales_agent.agenda_horarios(p_eventos, p_telefone, NULL, p_agora,
            jsonb_strip_nulls(jsonb_build_object('faixa', faixa, 'dia_semana', f_dow, 'data', f_data,
                                                 'a_partir', COALESCE(f_ini, p_ini))));
    recorte := btrim(
      CASE WHEN f_data IS NOT NULL THEN 'no dia ' || to_char(f_data, 'DD/MM')
                                        || ' (' || sales_agent.fmt_dias(ARRAY[EXTRACT(ISODOW FROM f_data)::integer]) || ')'
           WHEN f_dow IS NOT NULL THEN CASE WHEN f_dow >= 6 THEN 'no ' ELSE 'na ' END || sales_agent.fmt_dias(ARRAY[f_dow])
           ELSE '' END
      || CASE WHEN f_ini IS NOT NULL THEN ' a partir de ' || to_char(f_ini, 'DD/MM')
                                         || ' (' || sales_agent.fmt_dias(ARRAY[EXTRACT(ISODOW FROM f_ini)::integer]) || ')'
              ELSE '' END);
    -- Agenda com erro: o texto de HORARIOS_DISPONIVEIS já orienta a Giulia
    IF ag->>'erro' IS NULL THEN
      IF jsonb_array_length(ag->'sugestoes') > 0 THEN
        pedidos := ag;
        -- Dia da semana pedido: as datas desse dia, da mais próxima (a partir
        -- de amanhã, ou da data de início) até antes do primeiro horário da
        -- lista, ficaram sem horário. A linha diz quais, sem o motivo (rodada
        -- de 11/11, execução 6899: "sim, tem horários na quinta" sem dizer
        -- que a quinta de amanhã não tinha)
        IF f_dow IS NOT NULL THEN
          d_prox := GREATEST(hoje + 1, COALESCE(p_ini, hoje + 1));
          d_prox := d_prox + (f_dow - EXTRACT(ISODOW FROM d_prox)::integer + 7) % 7;
          SELECT regexp_replace(string_agg(to_char(g.d, 'DD/MM'), ', ' ORDER BY g.d), ', ([^,]*)$', ' e \1')
            INTO pulados
            FROM generate_series(d_prox::timestamp,
                                 (SELECT min(((s->>'inicio')::timestamptz AT TIME ZONE tz)::date)
                                    FROM jsonb_array_elements(ag->'sugestoes') AS s) - 1,
                                 interval '7 days') AS g(d);
        END IF;
        linhas := linhas || to_jsonb('Ela pediu horários ' || recorte
          || COALESCE(': não há horário livre em ' || pulados, '') || '.');
      ELSIF f_ini IS NOT NULL AND ag->>'motivo' = 'fora_do_prazo' THEN
        -- Além do prazo máximo: a linha diz até quando dá para marcar, e a
        -- lista vem da última semana dentro do prazo (os horários mais
        -- próximos do que ela pediu)
        linhas := linhas || to_jsonb('Ela pediu horários ' || recorte || ': nenhum disponível ('
          || sales_agent.fmt_motivo(ag->>'motivo', dur) || '; o prazo vai até ' || to_char(ultimo, 'DD/MM') || ').');
        ag2 := sales_agent.agenda_horarios(p_eventos, p_telefone, NULL, p_agora,
                 jsonb_strip_nulls(jsonb_build_object('faixa', faixa, 'dia_semana', f_dow, 'a_partir', ultimo - 6)));
        IF ag2->>'erro' IS NULL AND jsonb_array_length(ag2->'sugestoes') > 0 THEN
          pedidos := ag2;
        END IF;
      ELSE
        linhas := linhas || to_jsonb('Ela pediu horários ' || recorte || ': nenhum disponível'
          || COALESCE(' (' || sales_agent.fmt_motivo(ag->>'motivo', dur) || ')', '') || '.');
      END IF;
    END IF;
  END IF;

  -- Sem lista do pedido: os próximos horários livres dentro da preferência.
  -- Sem nenhum nela, a lista geral.
  IF pedidos IS NULL AND COALESCE(h->>'resultado', '') <> 'livre'
     AND agp->>'erro' IS NULL AND jsonb_array_length(agp->'sugestoes') > 0 THEN
    pedidos := agp;
  END IF;
  IF pedidos IS NOT NULL THEN
    pedidos := jsonb_build_object('texto', sales_agent.fmt_sugestoes(pedidos->'sugestoes'),
                                  'sugestoes', pedidos->'sugestoes');
  END IF;

  -- Nome do perfil do WhatsApp do gênero que a terapeuta não atende, na
  -- primeira resposta da Giulia: a montagem do prompt acrescenta a pergunta do
  -- perfil. Mesma regra do nome informado (caso_do_nome), só no caso "fora".
  -- Só nas etapas da venda (quem já pagou ou tem consulta não recebe a
  -- pergunta). Não vale quando o perfil já está a confirmar pelo nome
  -- informado, nem quando esta mensagem já diz se a consulta é para alguém no
  -- perfil.
  -- Nada é gravado.
  IF (sit->>'primeira_resposta')::boolean IS TRUE
     AND (sit->>'perfil_a_confirmar')::boolean IS NOT TRUE
     AND sit->>'etapa' IN ('chegada', 'qualificacao', 'oferta', 'fechamento')
     AND COALESCE(c->>'fora_do_perfil', 'nada') NOT IN ('sim', 'nao') THEN
    SELECT genero_atendido INTO genero FROM sales_agent.business_config_runtime LIMIT 1;
    wpp_fora := sales_agent.caso_do_nome(genero, c->>'nome_perfil') = 'fora';
  END IF;

  RETURN sit || jsonb_build_object(
    'perfil_whatsapp_fora', COALESCE(wpp_fora, false),
    -- Ela falou de quando pode nesta mensagem: a montagem do prompt oferece a
    -- lista (falou_de_horarios)
    'falou_de_horarios', sales_agent.falou_de_horarios(c, reg, sit->>'etapa', cabe),
    'linhas', linhas,
    'linhas_texto', (SELECT COALESCE(string_agg(l, E'\n' ORDER BY n), '') FROM jsonb_array_elements_text(linhas) WITH ORDINALITY AS t(l, n)),
    'registro', reg,
    -- Horários livres do período ou dia pedido, ou NULL: no n8n, substituem as
    -- sugestões gerais no prompt e no registro dos horários oferecidos
    'horarios_pedidos', pedidos);
END;
$function$
;

-- Datas com hora citadas num texto (resposta da Giulia, prompt, resultado de
-- ferramenta). A hora vale para a data se vier depois dela, até 101
-- caracteres, sem outra data no meio (a mesma regra do bug #28): "29/10
-- (quinta-feira) às 18h" e "22/10, estão disponíveis: 13h30, 18h". Não contam
-- como horário: a hora antes da data; o fim de um intervalo ("das 18h às
-- 20h" conta só 18h); duração ("dura 2 horas", "duração de 1h30"); e, sem
-- "às", "das" ou "até" antes, a hora igual à duração da consulta da
-- terapeuta ("2 horas" ou "2h" quando a consulta dura 2 horas). Ano: a
-- próxima data com esse dia e mês (proxima_data).
CREATE OR REPLACE FUNCTION sales_agent.horarios_no_texto(p_texto text, p_agora timestamp with time zone DEFAULT now())
 RETURNS timestamp with time zone[]
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
  tz constant text := 'America/Sao_Paulo';
  -- Um pedaço é uma data (DD/MM, com ou sem ano) ou uma hora (18h, 18h30,
  -- 18:30, 18 horas)
  pedaco constant text :=
       '(?<![0-9/])[0-9]{1,2}/[0-9]{1,2}(?:/[0-9]{2,4})?(?![0-9/])'
    || '|(?<![0-9:/])[0-9]{1,2}(?:[hH](?:[0-9]{2})?(?![0-9])|:[0-9]{2}(?![0-9])|\s?[hH]oras?(?![A-Za-zÀ-ÿ]))';
  letra  constant text := 'A-Za-zÀ-ÖØ-öø-ÿ';
  txt    text := replace(COALESCE(p_texto, ''), chr(160), ' ');
  hoje   date := (p_agora AT TIME ZONE tz)::date;
  dur    integer;
  pedacos text[];
  entre   text[];
  tok     text;
  antes   text;
  dia     date;
  dist    integer := 0;      -- caracteres entre o fim da data e esta hora
  ant_hora boolean := false; -- o pedaço anterior foi uma hora
  w       text[];
  pal1    text;              -- palavra logo antes da hora
  pal2    text;              -- a palavra antes dessa
  m       text[];
  hh      integer;
  mi      integer;
  marca   boolean;           -- a hora vem logo depois de "às", "das" ou "até"
  res     timestamptz[] := '{}';
BEGIN
  SELECT duracao_consulta_minutos INTO dur FROM sales_agent.business_config_runtime LIMIT 1;

  -- Os pedaços, em ordem, e o texto entre eles (entre[i] vem antes de pedacos[i])
  pedacos := ARRAY(SELECT x[1] FROM regexp_matches(txt, '(' || pedaco || ')', 'g') AS x);
  entre   := regexp_split_to_array(txt, pedaco);

  FOR i IN 1 .. COALESCE(cardinality(pedacos), 0) LOOP
    tok   := pedacos[i];
    antes := COALESCE(entre[i], '');
    dist  := dist + length(antes);

    IF strpos(tok, '/') > 0 THEN
      -- Data: as horas seguintes valem para ela
      dia := sales_agent.proxima_data(tok, hoje);
      dist := 0;
      ant_hora := false;
      CONTINUE;
    END IF;

    -- Hora. Fim de intervalo ("18h às 20h", "18h-20h") na mesma linha: não
    -- conta. Hora na linha de baixo ("- 14h", "- 18h") é item de lista: conta.
    IF ant_hora AND antes ~ '^[ \t]*([àÀaA][sS]?|[aA][tT][éÉeE]|-|–)[ \t]*$' THEN
      dist := dist + length(tok);
      CONTINUE;
    END IF;
    ant_hora := true;

    w := regexp_match(antes, '(?:([' || letra || ']+)[^' || letra || ']+)?([' || letra || ']+)[^' || letra || ']*$');
    pal1  := w[2];
    pal2  := w[1];
    marca := COALESCE(pal1 ~ '^([àÀaA][sS]|[dD][aA][sS]|[aA][tT][éÉeE])$', false);
    m  := regexp_match(tok, '^([0-9]{1,2})(?:[hH]([0-9]{2})?|:([0-9]{2})|\s?[hH]oras?)$');
    hh := m[1]::integer;
    mi := COALESCE(m[2], m[3], '0')::integer;

    IF dia IS NOT NULL AND dist <= 101 AND hh <= 23 AND mi <= 59
       -- duração: "dura 2 horas", "duração de 1h30", "leva 2h"
       AND COALESCE(pal1 ~* '^(dura|leva)' OR pal2 ~* '^(dura|leva)', false) IS FALSE
       -- sem "às", "das" ou "até", a hora igual à duração da consulta é a duração
       AND (marca OR dur IS NULL OR hh * 60 + mi <> dur) THEN
      res := res || ((dia + make_time(hh, mi, 0)) AT TIME ZONE tz);
    END IF;
    dist := dist + length(tok);
  END LOOP;

  RETURN ARRAY(SELECT DISTINCT x FROM unnest(res) AS x ORDER BY x);
END;
$function$
;

-- Grava o que a resposta enviada da Giulia mostrou à cliente. Chamada depois
-- de o envio dar certo, só nas etapas antes do pagamento.
-- Valores: o texto traz o valor da consulta (R$490,00, R$ 490,00 ou R$490).
-- Horários: o texto traz a data e a hora de uma das sugestões, achadas pela
-- horarios_no_texto (a mesma regra da conferir_resposta).
CREATE OR REPLACE FUNCTION sales_agent.registrar_fatos_resposta(p_telefone text, p_wamid text, p_texto text, p_sugestoes jsonb, p_etapa text, p_agora timestamp with time zone DEFAULT now())
 RETURNS jsonb
 LANGUAGE plpgsql
AS $function$
DECLARE
  tz constant text := 'America/Sao_Paulo';
  cfg      record;
  v        numeric;
  norm     text;
  inteiro  text;
  cent     text;
  padrao   text;
  s        jsonb;
  t        timestamptz;
  citados  timestamptz[];
  achou    jsonb := '[]'::jsonb;
  gravados text[] := '{}';
BEGIN
  IF COALESCE(p_texto, '') = '' OR p_etapa IS NULL
     OR p_etapa NOT IN ('chegada', 'qualificacao', 'oferta', 'fechamento') THEN
    RETURN jsonb_build_object('gravados', '[]'::jsonb);
  END IF;

  -- Espaço comum ou espaço "duro" entre R$ e o número não conta
  norm := regexp_replace(replace(p_texto, chr(160), ' '), 'R\$\s+', 'R$', 'g');

  SELECT * INTO cfg FROM sales_agent.business_config_runtime LIMIT 1;
  v := cfg.consulta_total_centavos / 100.0;
  IF v IS NOT NULL THEN
    inteiro := translate(to_char(trunc(v), 'FM999,999,990'), ',', '.');
    cent    := lpad(round((v - trunc(v)) * 100)::integer::text, 2, '0');
    -- Com ou sem o separador de milhar; centavos ",00" opcionais
    padrao := 'R\$(' || replace(inteiro, '.', '\.')
              || CASE WHEN strpos(inteiro, '.') > 0 THEN '|' || replace(inteiro, '.', '') ELSE '' END || ')'
              || CASE WHEN cent = '00' THEN '(,00)?' ELSE ',' || cent END
              || '(?!,?[0-9])';
    IF norm ~ padrao THEN
      INSERT INTO sales_agent.fatos_conversa (telefone, tipo, valor_consulta, origem, wamid, criado_em)
      VALUES (p_telefone, 'valores_informados', v, 'sistema', p_wamid, p_agora);
      gravados := gravados || 'valores_informados'::text;
    END IF;
  END IF;

  -- Sugestões citadas no texto (data e hora), pela horarios_no_texto
  citados := sales_agent.horarios_no_texto(p_texto, p_agora);
  FOR s IN SELECT x FROM jsonb_array_elements(COALESCE(p_sugestoes, '[]'::jsonb)) AS x LOOP
    t := (s->>'inicio')::timestamptz;
    CONTINUE WHEN t IS NULL;
    IF t = ANY (citados) THEN
      achou := achou || jsonb_build_array(s->'inicio');
    END IF;
  END LOOP;
  IF jsonb_array_length(achou) > 0 THEN
    INSERT INTO sales_agent.fatos_conversa (telefone, tipo, detalhes, origem, wamid, criado_em)
    VALUES (p_telefone, 'horarios_oferecidos', jsonb_build_object('horarios', achou), 'sistema', p_wamid, p_agora);
    gravados := gravados || 'horarios_oferecidos'::text;
  END IF;

  RETURN jsonb_build_object('gravados', to_jsonb(gravados));
END;
$function$
;


-- Conferência da resposta antes do envio — tarefa 3.18, fase D2 (23 e 27/11/2026).

-- Ferramentas da Giulia, num lugar só, e se cada uma age (muda algo fora da
-- conversa: cobrança, agenda, transferência). Usada pela nomes_internos_no_texto
-- (nome de ferramenta não vai para a cliente) e pela ferramenta_age.
-- Ao criar ou renomear uma ferramenta no n8n, mudar aqui também.
CREATE OR REPLACE FUNCTION sales_agent.ferramentas_da_giulia()
 RETURNS TABLE(nome text, age boolean)
 LANGUAGE sql
 IMMUTABLE
AS $function$
  VALUES ('Agendar Consulta', true),
         ('Consultar Agendamento', false),
         ('Consultar Base de Conhecimento', false),
         ('Gerar Cobrança', true),
         ('Reagendar Consulta', true),
         ('Transferir para Humano', true),
         ('Verificar Horário', false),
         ('Verificar Pagamento', false);
$function$
;

-- Nome da ferramenta como está na ferramentas_da_giulia, a partir do nome que
-- o n8n devolve: compara sem acento, espaço nem sublinhado
-- ("Verificar_Horário" = "Verificar Horário"). NULL se não for conhecida.
CREATE OR REPLACE FUNCTION sales_agent.ferramenta_conhecida(p_nome text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT f.nome
    FROM sales_agent.ferramentas_da_giulia() AS f
   WHERE regexp_replace(lower(f.nome), '[^a-z0-9]', '', 'g') = regexp_replace(lower(p_nome), '[^a-z0-9]', '', 'g')
      OR regexp_replace(translate(lower(f.nome), 'áàâãéêíóôõúç', 'aaaaeeiooouc'), '[^a-z0-9]', '', 'g')
       = regexp_replace(translate(lower(p_nome), 'áàâãéêíóôõúç', 'aaaaeeiooouc'), '[^a-z0-9]', '', 'g')
   LIMIT 1;
$function$
;

-- A ferramenta usada age (muda algo fora da conversa)? Nome que não está na
-- lista conta como ferramenta que age. Depois de ferramenta que age, a
-- conferência não exige a lista de horários.
CREATE OR REPLACE FUNCTION sales_agent.ferramenta_age(p_nome text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
AS $function$
  SELECT COALESCE((
    SELECT f.age
      FROM sales_agent.ferramentas_da_giulia() AS f
     WHERE f.nome = sales_agent.ferramenta_conhecida(p_nome)), true);
$function$
;

-- Nomes internos que a resposta cita, como estão escritos:
-- - palavra em maiúsculas com sublinhado (SITUACAO_DA_CLIENTE);
-- - título do prompt que a Giulia recebeu: duas ou mais palavras seguidas em
--   maiúsculas (ORDEM OBRIGATÓRIA, PERGUNTA CONVITE), e rótulo de uma letra e
--   um número (C1). Os títulos saem do próprio prompt: quando o prompt muda, a
--   conferência acompanha;
-- - nome de ferramenta (ferramentas_da_giulia), com espaço ou sublinhado.
CREATE OR REPLACE FUNCTION sales_agent.nomes_internos_no_texto(p_texto text, p_prompt text DEFAULT NULL::text)
 RETURNS text[]
 LANGUAGE sql
 STABLE
AS $function$
  WITH t AS (
    SELECT COALESCE(p_texto, '') AS txt, COALESCE(p_prompt, '') AS prompt
  ),
  titulos AS (
    SELECT DISTINCT m[1] AS nome
      FROM t, regexp_matches(t.prompt,
             '(?<![A-Za-zÀ-ÿ0-9_])([A-ZÀÁÂÃÉÊÍÓÔÕÚÇ]{2,}(?: (?:[AEO] )?[A-ZÀÁÂÃÉÊÍÓÔÕÚÇ]{2,})+|[A-Z][0-9]{1,2})(?![A-Za-zÀ-ÿ0-9_])',
             'g') AS m
  ),
  achados AS (
    SELECT m[1] AS nome
      FROM t, regexp_matches(t.txt, '([A-ZÀÁÂÃÉÊÍÓÔÕÚÇ][A-ZÀÁÂÃÉÊÍÓÔÕÚÇ0-9]*(?:_[A-ZÀÁÂÃÉÊÍÓÔÕÚÇ0-9]+)+)', 'g') AS m
    UNION
    SELECT ti.nome
      FROM t, titulos AS ti
     WHERE t.txt ~ ('(?<![A-Za-zÀ-ÿ0-9_])' || ti.nome || '(?![A-Za-zÀ-ÿ0-9_])')
    UNION
    SELECT f.nome
      FROM t, sales_agent.ferramentas_da_giulia() AS f
     WHERE t.txt ~ ('(?<![A-Za-zÀ-ÿ])' || replace(f.nome, ' ', '[ _]') || '(?![A-Za-zÀ-ÿ])')
  )
  SELECT COALESCE(array_agg(nome ORDER BY nome), '{}') FROM achados;
$function$
;

-- Confere a resposta da Giulia antes do envio, grava a conferência e devolve o
-- que fazer. Recebe o texto, o prompt que a Giulia recebeu, a lista de
-- HORARIOS_DISPONIVEIS (as sugestões, {inicio, fmt}), se a cliente falou de
-- horários nesta mensagem (falou_de_horarios da fatos_e_etapa) e os passos das
-- ferramentas desta resposta (action.tool e observation, como o AI Agent do
-- n8n devolve; na 2ª tentativa, os das duas). A 1ª reprovação refaz a
-- resposta, menos depois de Transferir para Humano; na 2ª, só a lista não
-- oferecida deixa enviar. Devolve acao, motivo_texto e transferiu.
CREATE OR REPLACE FUNCTION sales_agent.conferir_resposta(p_telefone text, p_wamid text, p_execucao text, p_tentativa integer, p_texto text, p_prompt text, p_lista jsonb, p_falou_de_horarios boolean, p_ferramentas jsonb DEFAULT NULL::jsonb, p_agora timestamp with time zone DEFAULT now())
 RETURNS jsonb
 LANGUAGE plpgsql
AS $function$
DECLARE
  passos     jsonb := CASE WHEN jsonb_typeof(p_ferramentas) = 'array' THEN p_ferramentas ELSE '[]'::jsonb END;
  tentativa  integer := CASE WHEN p_tentativa = 2 THEN 2 ELSE 1 END;
  usadas     text[];
  agiram     text[];
  devolvido  text;
  nomes      text[];
  citados    timestamptz[];
  lista      timestamptz[];
  conferidos timestamptz[];
  fora       timestamptz[];
  motivos    text[] := '{}';
  frases     text[] := '{}';
  aprovada   boolean;
  acao       text;
  transferiu boolean;
  reg_id     bigint;
BEGIN
  -- Ferramentas usadas nesta resposta e o que devolveram
  SELECT COALESCE(array_agg(DISTINCT x.n ORDER BY x.n), '{}') INTO usadas
    FROM (SELECT COALESCE(s->'action'->>'tool', s->>'tool') AS n FROM jsonb_array_elements(passos) AS s) AS x
   WHERE COALESCE(x.n, '') <> '';
  agiram := ARRAY(SELECT u FROM unnest(usadas) AS u WHERE sales_agent.ferramenta_age(u) ORDER BY u);
  transferiu := EXISTS (SELECT 1 FROM unnest(usadas) AS u WHERE sales_agent.ferramenta_conhecida(u) = 'Transferir para Humano');
  SELECT string_agg(CASE jsonb_typeof(s->'observation') WHEN 'string' THEN s->>'observation' ELSE (s->'observation')::text END, E'\n')
    INTO devolvido
    FROM jsonb_array_elements(passos) AS s;

  -- 0. Resposta vazia (1.7, 12/12): sem nenhum texto para a cliente. O WhatsApp
  --    recusa a mensagem vazia, e a cliente ficaria sem resposta.
  IF COALESCE(p_texto, '') !~ '[^[:space:]]' THEN
    motivos := motivos || 'resposta_vazia'::text;
    frases  := frases || 'estava vazia, sem nenhum texto para a cliente'::text;
  END IF;

  -- 1. Nome interno
  nomes := sales_agent.nomes_internos_no_texto(p_texto, p_prompt);
  IF cardinality(nomes) > 0 THEN
    motivos := motivos || 'nome_interno'::text;
    frases  := frases || ('citava nomes internos do sistema, que a cliente não pode ver (' || array_to_string(nomes, ', ') || ')');
  END IF;

  -- 2. Data com hora fora do que a Giulia recebeu: a lista, o prompt (horário
  --    escolhido, pedido, consulta marcada, prazo do PIX) e o que as
  --    ferramentas devolveram nesta resposta
  citados := sales_agent.horarios_no_texto(p_texto, p_agora);
  lista := ARRAY(SELECT (s->>'inicio')::timestamptz
                   FROM jsonb_array_elements(CASE WHEN jsonb_typeof(p_lista) = 'array' THEN p_lista ELSE '[]'::jsonb END) AS s
                  WHERE COALESCE(s->>'inicio', '') <> '');
  conferidos := lista || sales_agent.horarios_no_texto(p_prompt, p_agora) || sales_agent.horarios_no_texto(devolvido, p_agora);
  fora := ARRAY(SELECT c FROM unnest(citados) AS c WHERE c <> ALL (conferidos) ORDER BY c);
  IF cardinality(fora) > 0 THEN
    motivos := motivos || 'horario_fora_da_lista'::text;
    frases  := frases || ('citava horários que não estão na lista de horários disponíveis nem foram conferidos ('
      || (SELECT string_agg(sales_agent.fmt_data_hora(f), '; ' ORDER BY f) FROM unnest(fora) AS f) || ')');
  END IF;

  -- 3. A cliente falou de horários e a resposta não oferece nenhum da lista.
  --    Não vale com lista vazia nem depois de ferramenta que age (a resposta
  --    é sobre a cobrança, a agenda ou a transferência).
  IF p_falou_de_horarios IS TRUE AND cardinality(lista) > 0 AND cardinality(agiram) = 0
     AND NOT (citados && lista) THEN
    motivos := motivos || 'lista_nao_oferecida'::text;
    frases  := frases || 'não oferecia os horários da lista de horários disponíveis, e a cliente falou de horários'::text;
  END IF;

  aprovada := cardinality(motivos) = 0;
  acao := CASE WHEN aprovada THEN 'enviar'
               -- 1ª reprovação: sempre refaz, também depois de marcar, remarcar
               -- ou gerar o PIX (o sistema recusa repetir a ação, e a memória
               -- guarda o que a ferramenta fez). Menos depois de transferir: a
               -- conversa já está com a terapeuta, e o aviso da nova tentativa,
               -- gravado como mensagem humana depois da transferência, faria a
               -- Contexto da Conversa não perceber quando o atendimento volta
               -- para a Giulia.
               WHEN tentativa = 1 AND NOT transferiu THEN 'refazer'
               -- 2ª tentativa só sem a lista: não tem erro que a cliente veja,
               -- e enviar é melhor do que fazer a cliente esperar
               WHEN tentativa = 2 AND motivos = ARRAY['lista_nao_oferecida'::text] THEN 'enviar'
               ELSE 'mensagem_padrao' END;

  INSERT INTO sales_agent.conferencias_resposta (telefone, wamid, execucao, tentativa, aprovada, motivos, acao, detalhes, texto, criado_em)
  VALUES (p_telefone, NULLIF(p_wamid, ''), NULLIF(p_execucao, ''), tentativa, aprovada, motivos, acao,
          jsonb_strip_nulls(jsonb_build_object(
            'nomes_internos',       CASE WHEN cardinality(nomes) > 0 THEN to_jsonb(nomes) END,
            'horarios_fora',        CASE WHEN cardinality(fora) > 0 THEN to_jsonb(fora) END,
            'ferramentas',          CASE WHEN cardinality(usadas) > 0 THEN to_jsonb(usadas) END,
            'ferramentas_que_agem', CASE WHEN cardinality(agiram) > 0 THEN to_jsonb(agiram) END)),
          CASE WHEN NOT aprovada THEN p_texto END,
          p_agora)
  RETURNING id INTO reg_id;

  RETURN jsonb_build_object(
    'aprovada',      aprovada,
    'acao',          acao,
    'motivos',       to_jsonb(motivos),
    -- Para o aviso à Giulia ("...não foi enviada porque {motivo}.") e o alerta
    'motivo_texto',  CASE WHEN NOT aprovada THEN array_to_string(frases, '; ') END,
    'nomes_internos', to_jsonb(nomes),
    'horarios_fora', (SELECT COALESCE(jsonb_agg(sales_agent.fmt_data_hora(f) ORDER BY f), '[]'::jsonb) FROM unnest(fora) AS f),
    'ferramentas_que_agem', to_jsonb(agiram),
    -- Para a Mensagem Padrão: depois de transferir, avisa a transferência
    'transferiu',    transferiu,
    'registro',      reg_id);
END;
$function$
;


CREATE OR REPLACE FUNCTION public.get_knowledge_base(org_id uuid, category_filter text DEFAULT NULL::text)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'sales_agent'
AS $function$
DECLARE
  result text := '';
  row_record record;
  cfg sales_agent.business_config%ROWTYPE;
  bloco text;
  quer_tudo boolean := (category_filter IS NULL OR category_filter = '');
BEGIN
  SELECT * INTO cfg FROM sales_agent.business_config WHERE organization_id = org_id;

  -- PRECOS
  IF cfg.organization_id IS NOT NULL AND (quer_tudo OR category_filter = 'precos') THEN
    bloco := ''
      -- Primeiro o que ela entrega, depois quanto custa. A ordem do bloco
      -- é a ordem em que o prompt manda falar.
      || COALESCE('o_que_acontece_na_consulta_inicial: ' || cfg.descricao_consulta_inicial || E'\n', '')
      || 'duracao_consulta: '       || sales_agent.fmt_duracao(cfg.duracao_consulta_minutos) || E'\n'
      || 'consulta_inicial: '       || sales_agent.fmt_brl(cfg.consulta_total) || E'\n'
      || 'sinal_para_agendar: '     || sales_agent.fmt_brl(cfg.sinal) || E'\n'
      || 'forma_pagamento_sinal: '  || cfg.forma_pagamento_sinal || E'\n'
      || 'valor_restante: '         || sales_agent.fmt_brl(cfg.consulta_total - cfg.sinal) || E'\n'
      || COALESCE('quando_pagar_restante: '     || cfg.quando_pagar_restante     || E'\n', '')
      || COALESCE('formas_pagamento_restante: ' || cfg.formas_pagamento_restante || E'\n', '')
      || COALESCE('tratamento_completo_medio: ' || sales_agent.fmt_brl(cfg.tratamento_medio) || E'\n', '')
      || COALESCE('observacao_tratamento: '     || cfg.observacao_tratamento || E'\n', '')
      || 'aceita_parcelamento_do_restante: '
         || CASE WHEN cfg.aceita_parcelamento THEN 'sim' ELSE 'não' END || E'\n'
      || COALESCE('parcelamento_max_vezes: ' || cfg.parcelamento_max_vezes::text || E'\n', '')
      || 'sinal_pode_ser_parcelado: não' || E'\n'
      || 'aceita_convenio: ' || CASE WHEN cfg.aceita_convenio THEN 'sim' ELSE 'não' END
      || COALESCE(E'\n' || 'observacoes: ' || cfg.observacoes_precos, '');
    result := result || '## PRECOS' || E'\n' || bloco || E'\n\n';
  END IF;

  -- LOCAL_E_HORARIOS
  IF cfg.organization_id IS NOT NULL AND (quer_tudo OR category_filter = 'local_e_horarios') THEN
    bloco := ''
      || 'atende_online: ' || CASE WHEN cfg.atende_online THEN 'sim' ELSE 'não' END || E'\n'
      || COALESCE('plataforma_online: '   || cfg.plataforma_online   || E'\n', '')
      || 'atende_presencial: ' || CASE WHEN cfg.atende_presencial THEN 'sim' ELSE 'não' END || E'\n'
      || COALESCE('cidade: '              || cfg.cidade              || E'\n', '')
      || COALESCE('endereco: '            || cfg.endereco            || E'\n', '')
      || COALESCE('observacao_endereco: ' || cfg.observacao_endereco || E'\n', '')
      || COALESCE('horarios_de_atendimento: '
                  || sales_agent.fmt_horarios(cfg.organization_id) || E'\n', '')
      || COALESCE('observacoes_horarios: ' || cfg.observacoes_horarios || E'\n', '')
      -- Antecedência mínima: para a Giulia responder quando a cliente perguntar.
      -- Sem ela, a Giulia disse que não havia prazo mínimo (23/11, execução
      -- 6978). As recusas de horário continuam sem o motivo (fmt_motivo).
      || 'antecedencia_minima_agendamento: '
         || cfg.antecedencia_minima_horas::text || ' horas' || E'\n'
      || 'duracao_consulta: ' || sales_agent.fmt_duracao(cfg.duracao_consulta_minutos)
      || COALESCE(E'\n' || 'o_que_acontece_na_consulta_inicial: ' || cfg.descricao_consulta_inicial, '');
    result := result || '## LOCAL_E_HORARIOS' || E'\n' || bloco || E'\n\n';
  END IF;

  -- Demais categorias: texto livre
  FOR row_record IN
    SELECT category, content
    FROM public.knowledge_base_text
    WHERE organization_id = org_id
      AND category NOT IN ('precos', 'local_e_horarios')
      AND (quer_tudo OR category = category_filter)
    ORDER BY category
  LOOP
    result := result || '## ' || upper(row_record.category) || E'\n' ||
              row_record.content || E'\n\n';
  END LOOP;

  RETURN json_build_object('knowledge', result);
END;
$function$
;


-- 9. View e gatilho ------------------------------------------------------------

CREATE OR REPLACE VIEW sales_agent.business_config_runtime AS
 SELECT organization_id,
    (sinal * 100::numeric)::integer AS sinal_centavos,
    (consulta_total * 100::numeric)::integer AS consulta_total_centavos,
    duracao_consulta_minutos,
    intervalo_entre_consultas_minutos,
    antecedencia_minima_horas,
    janela_maxima_dias,
    moeda,
    COALESCE(( SELECT json_agg(json_build_object('dia', h.dia_semana, 'inicio', to_char(h.hora_inicio::interval, 'HH24:MI'::text), 'fim', to_char(h.hora_fim::interval, 'HH24:MI'::text)) ORDER BY h.dia_semana, h.hora_inicio) AS json_agg
           FROM sales_agent.horarios_atendimento h
          WHERE h.organization_id = c.organization_id), '[]'::json) AS blocos_atendimento,
    antecedencia_reagendamento_horas,
    limite_reagendamentos,
    intervalo_nova_consulta_dias,
    validade_pix_horas,
    validade_fatos_dias,
    genero_atendido,
    atende_online,
    atende_presencial,
    plataforma_online,
    endereco,
    observacao_endereco,
    nome_exibicao,
    instrucoes_online,
    instrucoes_presencial,
    telegram_chat_terapeuta,
    telegram_chat_operacao,
    COALESCE(telegram_chat_terapeuta, telegram_chat_operacao) AS chat_alerta_terapeuta,
    CASE WHEN telegram_chat_terapeuta IS NULL THEN '(para a terapeuta) '::text ELSE ''::text END AS prefixo_alerta_terapeuta
   FROM sales_agent.business_config c;

CREATE OR REPLACE TRIGGER trg_touch_business_config BEFORE UPDATE ON sales_agent.business_config FOR EACH ROW EXECUTE FUNCTION sales_agent.touch_business_config();


-- 10. RLS ligado em todas as tabelas -------------------------------------------

ALTER TABLE public.knowledge_base_text ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.app_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.business_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.cobranca_tipos ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.cobrancas ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.conferencias_resposta ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.fatos_conversa ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.horarios_atendimento ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.n8n_chat_histories ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_agent.processed_messages ENABLE ROW LEVEL SECURITY;


-- 11. Políticas de RLS ----------------------------------------------------------

-- O CRM não chama get_knowledge_base. O n8n usa a chave service_role, que ignora
-- o RLS. A policy abaixo continua exigindo auth.uid() para anon e authenticated,
-- que não recebem grant nesta tabela (seção 13).
DROP POLICY IF EXISTS knowledge_base_text_org_isolate ON public.knowledge_base_text;
CREATE POLICY knowledge_base_text_org_isolate ON public.knowledge_base_text AS PERMISSIVE FOR ALL TO public USING ((organization_id = ( SELECT profiles.organization_id
   FROM public.profiles
  WHERE (profiles.id = auth.uid()))));


-- 12. Comentários (documentação dentro do banco) -------------------------------

COMMENT ON TABLE sales_agent.business_config IS 'Fonte única dos dados de negócio por terapeuta. Valores em reais. A Giulia lê via get_knowledge_base (formatado para falar); a cobrança lê via business_config_runtime (centavos para a API). Nunca escrever esses valores em knowledge_base_text.';

COMMENT ON COLUMN sales_agent.business_config.antecedencia_minima_horas IS 'Não oferecer horário antes de agora + N horas. Evita agendar para daqui a 20 minutos.';

COMMENT ON COLUMN sales_agent.business_config.intervalo_entre_consultas_minutos IS 'Folga mínima entre o fim de um compromisso e o início do próximo atendimento. Usada em dois lugares pela função agenda_horarios: todo compromisso da agenda é expandido por este valor nos dois lados, e as sugestões de horário ficam espaçadas de (duracao_consulta_minutos + este valor). Zero = atendimentos colados.';

COMMENT ON COLUMN sales_agent.business_config.janela_maxima_dias IS 'Não oferecer horário depois de hoje + N dias. Evita agendar para daqui a seis meses.';

COMMENT ON TABLE sales_agent.horarios_atendimento IS 'Blocos de atendimento por dia da semana. Duas linhas no mesmo dia = intervalo entre elas (almoço). Fonte única dos horários — a business_config não guarda mais hora_inicio/hora_fim.';

COMMENT ON COLUMN sales_agent.business_config.antecedencia_reagendamento_horas IS 'A Giulia só reagenda se a consulta atual começar daqui a pelo menos N horas. Dentro do prazo, ela informa a regra e transfere para a terapeuta.';

COMMENT ON COLUMN sales_agent.business_config.limite_reagendamentos IS 'Quantas vezes a mesma consulta pode ser reagendada pela Giulia. Vazio = sem limite.';

COMMENT ON COLUMN sales_agent.business_config.intervalo_nova_consulta_dias IS 'A Giulia só vende nova consulta inicial se a cliente não tiver consulta marcada pela Giulia no futuro nem nos últimos N dias. Consulta recente: transfere para a terapeuta.';

COMMENT ON COLUMN sales_agent.cobrancas.usada_em IS 'Quando o sinal foi usado para marcar a primeira consulta. Preenchido uma vez e nunca liberado pelo sistema: devolução, retenção ou crédito é decisão da terapeuta.';

COMMENT ON COLUMN sales_agent.business_config.validade_pix_horas IS 'Por quantas horas o PIX do sinal vale depois de gerado. O sistema informa esse prazo ao banco ao criar a cobrança, e o banco recusa pagamento depois dele.';

COMMENT ON COLUMN sales_agent.cobrancas.expira_em IS 'Quando o PIX vence: o mesmo prazo informado ao banco na criação. O sistema decide por ele se reaproveita a cobrança ou gera outra; ao banco só pergunta se foi paga.';

COMMENT ON FUNCTION sales_agent.fmt_data_hora(timestamp with time zone) IS 'Data e hora por extenso no horário de Brasília (ex.: domingo, 04/10 às 10h22). Reaproveita fmt_dias e fmt_hora.';

COMMENT ON COLUMN sales_agent.cobrancas.status IS 'pendente → paga (registrar_pagamento) → estornada · pendente → expirada (marcar_expirada) · expirada → paga, se o banco confirmar o pagamento. Mudar a situação só pelas funções, que conferem a mudança permitida.';

COMMENT ON COLUMN sales_agent.cobrancas.confirmado_por IS 'Quem confirmou o pagamento: cliente (conferido numa conversa — "paguei" ou novo pedido de PIX), aviso (aviso do banco) ou varredura. Mede no piloto quantas vezes o aviso do banco falhou.';
COMMENT ON COLUMN sales_agent.cobrancas.reserva_inicio IS 'Horário reservado com este PIX (3.19). Vazio: PIX gerado sem horário escolhido.';
COMMENT ON COLUMN sales_agent.cobrancas.reserva_evento_id IS 'Evento da reserva na agenda Google (marca giulia_reserva = order_id). Ao ser pago e agendado, o mesmo evento vira a consulta (3.19).';
COMMENT ON COLUMN sales_agent.cobrancas.reserva_liberada_em IS 'Quando a rotina diária apagou da agenda a reserva vencida e não paga (3.19). Preenchida, a reserva não é tratada de novo.';

COMMENT ON FUNCTION sales_agent.registrar_pagamento(text, timestamp with time zone, text, text) IS 'Marca a cobrança como paga, a partir de pendente ou expirada (se o banco diz que foi pago, o dinheiro entrou). Devolve o telefone e se algo mudou; já paga devolve mudou = false. Pedido inexistente não devolve linha.';

COMMENT ON FUNCTION sales_agent.marcar_expirada(text) IS 'Marca a cobrança como expirada, só a partir de pendente e só depois do prazo (expira_em). Devolve o telefone e se algo mudou; ainda no prazo devolve mudou = false.';

COMMENT ON COLUMN sales_agent.horarios_atendimento.dia_semana IS '1=segunda ... 7=domingo. Padrão ISO 8601 — mesmo do EXTRACT(ISODOW) do Postgres, usado pela função agenda_horarios.';

COMMENT ON FUNCTION sales_agent.faixas_de_inicio(date, jsonb, integer, timestamp with time zone[], timestamp with time zone[]) IS 'Horários em que uma consulta pode começar num dia: dentro dos blocos de atendimento e fora dos intervalos proibidos. Os intervalos proibidos são abertos (encostar não é conflito), então um vão do tamanho exato da consulta conta como livre. Usada pela agenda_horarios.';

COMMENT ON FUNCTION sales_agent.agenda_horarios(jsonb, text, timestamp with time zone, timestamp with time zone, jsonb) IS 'Regras de horário da agenda num lugar só: expediente, antecedência mínima, prazo máximo e folga entre consultas. Recebe os eventos como o Google devolve e o telefone da cliente; as consultas dela não ocupam horário. Sem horário pedido, devolve até 3 sugestões nos 3 primeiros dias com vaga: no máximo 2 no mesmo dia, de períodos diferentes (periodos_do_dia); primeiro uma de cada período, depois horas diferentes das já escolhidas. Com p_filtro (faixa ou periodo, dia_semana, data, a_partir), só desse recorte; a faixa de horário (períodos, início mínimo, início antes ou depois de uma hora, término máximo) é conferida pela na_faixa; sem nenhuma, motivo diz por quê (faixa_curta quando a faixa não comporta a consulta). Data pedida: só ela. A partir de uma data: só dali em diante (data pedida vale mais). Dia da semana pedido: a próxima ocorrência primeiro, completada pelas seguintes, sem pular nenhuma com vaga. Também devolve as consultas da cliente. Com horário pedido, diz se está livre ou o motivo da recusa. Não tem valores padrão próprios: usa os da business_config. Devolve também ultimo_dia, o último dia do prazo de marcação (ultimo_dia_para_marcar). Devolve só dados. Reserva enquanto o PIX vale (3.19): evento com a marca giulia_reserva (o pedido do banco) vale com o PIX pendente e no prazo ou pago e ainda sem consulta marcada; a de outra cliente ocupa o horário, a da própria cliente sai em reservas (não é consulta e não ocupa para ela), e o horário que ela reservou não passa de novo pela antecedência nem pelo prazo (reservado = true). Reserva que não vale não ocupa; se o PIX dela ainda consta pendente e o evento cai no horário pedido, o pedido sai em reservas_a_conferir. Pago e já usado, o evento é a consulta. Marca sem cobrança: compromisso comum.';

COMMENT ON COLUMN sales_agent.business_config.validade_fatos_dias IS 'Por quantos dias um fato da conversa (decidiu, horário escolhido, valores informados...) ainda conduz a conversa. Mais velho que isso, a regra da etapa o ignora (o fato continua no registro). Padrão 30.';

COMMENT ON TABLE sales_agent.fatos_conversa IS 'Registro dos fatos da conversa, por cliente (3.18). Cada fato é uma linha nova, com quem anotou e o código da mensagem; nada é alterado nem apagado pela Giulia. De cada tipo vale o mais recente. A etapa não é guardada: é calculada pela situacao_da_conversa.';
COMMENT ON COLUMN sales_agent.fatos_conversa.tipo IS 'problema_contado, decidiu, horario_escolhido, fora_do_perfil, valores_informados, horarios_oferecidos (mudam a etapa) · conhece_trabalho (métrica; com decidiu = sim, leva à Oferta sem qualificação) · ja_fez_terapia, objecao, vai_pensar, origem_anuncio (métrica) · nome_informado (não muda a etapa; decide o perfil a confirmar) · preferencia_horario (não muda a etapa; quando ela pode ou prefere, guardado inteiro a cada mudança; recorta a lista de horários). Fora o conhece_trabalho, fato de métrica nunca muda a etapa.';
COMMENT ON COLUMN sales_agent.fatos_conversa.valor IS 'sim/nao, o tipo de objeção (preco, tempo, outra_pessoa, duvida_terapia, outra) ou, no nome informado, feminino/masculino/ambos.';
COMMENT ON COLUMN sales_agent.fatos_conversa.horario IS 'Horário escolhido pela cliente. Só gravado depois de a agenda_horarios confirmar que estava livre.';
COMMENT ON COLUMN sales_agent.fatos_conversa.valor_consulta IS 'Valor da consulta que a Giulia informou. O fato só vale enquanto for igual ao valor atual (preço sempre o atual).';
COMMENT ON COLUMN sales_agent.fatos_conversa.detalhes IS 'origem_anuncio: identificadores do anúncio (ctwa_clid, source_id...). horarios_oferecidos: os horários encontrados na resposta. preferencia_horario: quando ela pode ou prefere, inteiro ({"faixa": {"periodos", "inicio_min", "inicio_antes", "inicio_depois", "termino_max"}, "a_partir": "AAAA-MM-DD"}; {} = nenhuma).';
COMMENT ON COLUMN sales_agent.fatos_conversa.origem IS 'Quem anotou: classificador (antes da Giulia responder), sistema (depois do envio da resposta) ou meta (webhook).';
COMMENT ON COLUMN sales_agent.fatos_conversa.wamid IS 'Código da mensagem do WhatsApp que gerou o fato. O texto não é copiado: o CRM o guarda pelo mesmo código.';

COMMENT ON FUNCTION sales_agent.dia_iso(text) IS 'Nome do dia da semana para o número ISO (1 = segunda ... 7 = domingo). Usada para conferir o dia citado pela cliente com a data.';
COMMENT ON FUNCTION sales_agent.registrar_fatos_mensagem(text, text, jsonb, jsonb, jsonb, timestamp with time zone) IS 'Grava o que o classificador achou na mensagem da cliente ("nada" não é gravado), inclusive o nome informado (feminino, masculino ou ambos). Quando ela pode ou prefere: a preferência anterior, atualizada pela preferencia_nova com o que ela disse nesta mensagem e os horários oferecidos por último, é gravada inteira quando muda (preferencia_horario). Horário pedido: confere o dia da semana com a data e a agenda_horarios; só vira fato se estiver livre. Origem do anúncio: guarda os identificadores do referral da Meta. Modalidade (3.19): grava o fato modalidade (online ou presencial) quando a cliente diz qual quer.';
COMMENT ON FUNCTION sales_agent.situacao_da_conversa(text, jsonb, timestamp with time zone) IS 'Calcula a etapa (fora_do_perfil, agendada, pago_sem_consulta, aguardando_pagamento, fechamento, qualificacao, oferta, chegada — nesta ordem, a primeira que valer) e as linhas de fatos da SITUACAO_DA_CLIENTE, que só informam fatos. Um "vou pensar" ou uma objeção mais recente que a última decisão ou que o horário escolhido tira a cliente do Fechamento até ela decidir de novo. Devolve também valores_informados (o valor atual da consulta já foi informado nesta conversa), lido pela trava da cobrança. Devolve ainda perfil_a_confirmar: a terapeuta atende um gênero só (business_config.genero_atendido), o último nome de quem vai à consulta é do outro gênero ou serve para os dois e a conversa não confirmou que a consulta é para alguém no perfil (também lido pela trava da cobrança), e perfil_caso: "dois" quando o nome serve para os dois, "fora" quando é do gênero não atendido, pela caso_do_nome (lido pela montagem do prompt). Devolve também preferencia, quando ela pode ou prefere (a preferência de horário mais recente, com dita_em), lida pela fatos_e_etapa. Na etapa fora_do_perfil, uma linha informa que a conversa confirmou o perfil não atendido. Ignora fatos anteriores ao último sinal usado ou mais velhos que validade_fatos_dias (corte_dos_fatos). Não grava nada. Devolve também horario_escolhido (o horário escolhido vigente, o mesmo da linha, ou NULL), lido pela entrada interna para a Verificar Horário saber se a Giulia conferiu o horário que a cliente escolheu, e horarios_ja_oferecidos (a conversa já teve horários oferecidos, depois do corte), lido pela montagem do prompt na Oferta. A linha do horário escolhido diz se ele está reservado para ela (3.19); devolve também reserva, a reserva vigente da cliente (agenda_horarios), lida pela entrada interna. Modalidade (3.19, parte 5): devolve modalidade (a terapeuta atende as duas: a última que a cliente disse; atende uma só: essa) e, quando a terapeuta atende as duas e o horário escolhido ainda vale, a linha do horário diz a modalidade ou que ainda falta perguntar. Devolve também pix_sem_reserva (PIX pendente no prazo, sem reserva, quando ela não tem reserva vigente), lido pela entrada da mensagem para criar a reserva quando ela escolhe o horário depois do PIX. Oferta sem qualificação (oferta_direta) quando ela quer marcar e já conhece o trabalho, já contou o problema ou já recebeu uma resposta; quando contou o problema numa mensagem anterior, ou depois de receber valores ou horários; e quando a Giulia já respondeu duas vezes nesta conversa (histórico e conferencias_resposta, o menor dos dois). Assim são no máximo duas perguntas antes da oferta, e uma para quem quer marcar. Devolve também ja_conhece (o último conhece_trabalho é sim), lido pela montagem do prompt na Qualificação.';
COMMENT ON FUNCTION sales_agent.fatos_e_etapa(text, text, jsonb, jsonb, jsonb, timestamp with time zone) IS 'Chamada única do n8n antes da Giulia responder: registrar_fatos_mensagem + situacao_da_conversa, mais a linha do horário pedido que não está livre ou cujo dia da semana não bate com a data (com a data desse dia da semana mais próxima da data dita), a linha de quando ela pode ou prefere (a preferência de horário da situacao_da_conversa, com a data em que foi atualizada e o aviso de que vale no lugar do que ela disse antes, a faixa por extenso pela fmt_faixa e, sem nenhum horário nela, o motivo, menos o da antecedência) e a linha do horário escolhido no Fechamento quando o que ela pode ou prefere mudou nesta mensagem (se o horário escolhido fica dentro), e a linha do que ela perguntou nesta mensagem (data, dia da semana, com as datas mais próximas desse dia que ficaram sem horário, ou a partir de além do prazo, que não fica guardado: a linha diz até quando dá para marcar e a lista vem da última semana dentro do prazo). Os horários saem da agenda_horarios dentro da preferência; o pedido sem vaga, ou nenhum pedido, leva aos próximos horários dentro da preferência; sem nenhum nela, a lista geral. As linhas só informam fatos. Devolve horarios_pedidos (texto e sugestoes) quando há horários livres nesse recorte: no n8n, eles substituem as sugestões gerais. Devolve também perfil_whatsapp_fora: na primeira resposta, numa etapa da venda (chegada, qualificação, oferta ou fechamento), o nome do perfil do WhatsApp (classificador) é do gênero que a terapeuta não atende, pela caso_do_nome, o perfil não está a confirmar pelo nome informado e a mensagem não diz se a consulta é para alguém no perfil (lido pela montagem do prompt). Não grava o nome do perfil. Devolve também falou_de_horarios (falou_de_horarios), lido pela montagem do prompt, com o horário escolhido dentro ou não de quando ela pode ou prefere (p_escolhido_cabe). A antecedência nunca vai como motivo: a cliente ouve só que não há horário.';
COMMENT ON FUNCTION sales_agent.registrar_fatos_resposta(text, text, text, jsonb, text, timestamp with time zone) IS 'Grava valores_informados e horarios_oferecidos a partir da resposta enviada da Giulia. Só nas etapas antes do pagamento. Chamada depois de o envio dar certo. Os horários citados são achados pela horarios_no_texto, a mesma regra da conferir_resposta.';
COMMENT ON FUNCTION sales_agent.periodos_do_dia() IS 'Períodos do dia (manha, tarde, noite) com início e fim, num lugar só. Usada pela agenda_horarios e pela fatos_e_etapa.';
COMMENT ON FUNCTION sales_agent.proxima_data(text, date) IS 'Data escrita como DD/MM (com ou sem ano): a próxima com esse dia e mês, a partir de hoje. NULL se inválida. Usada pela registrar_fatos_mensagem e pela fatos_e_etapa.';
COMMENT ON FUNCTION sales_agent.fmt_motivo(text, integer) IS 'Motivo de um horário não estar disponível (fora_do_prazo, fora_do_expediente, sem_vaga, faixa_curta com a duração da consulta, ocupado), por extenso, para o prompt. A antecedência não tem texto (NULL): a cliente ouve só que não há horário, sem o motivo; quem chama tira o parêntese.';
COMMENT ON FUNCTION sales_agent.fmt_sugestoes(jsonb) IS 'Sugestões de horário (fmt) uma por linha, na ordem em que vieram, para HORARIOS_DISPONIVEIS. NULL se a lista estiver vazia. Usada pelo nó Calcular Horarios e pela fatos_e_etapa.';
COMMENT ON COLUMN sales_agent.business_config.genero_atendido IS 'Gênero que a terapeuta atende: mulheres, homens ou todos. Com mulheres ou homens, o sistema confere o nome de quem vai à consulta: nome do outro gênero ou que serve para os dois deixa o perfil a confirmar, e a cobrança só sai depois da confirmação. Com todos (padrão), não há conferência pelo nome. O texto do perfil que a Giulia diz fica na base de conhecimento (perfil_atendido): ao mudar um, conferir o outro.';

COMMENT ON COLUMN sales_agent.business_config.nome_exibicao IS 'Nome da terapeuta que a cliente vê nas mensagens do sistema (ex.: confirmação do agendamento, 3.13). Vazio: "a terapeuta".';

COMMENT ON COLUMN sales_agent.business_config.instrucoes_online IS 'Instruções para a consulta online, enviadas na confirmação do agendamento quando a cliente escolhe online (3.13). Opcional.';

COMMENT ON COLUMN sales_agent.business_config.instrucoes_presencial IS 'Instruções para a consulta presencial, enviadas na confirmação do agendamento quando a cliente escolhe presencial (3.13). Opcional.';

COMMENT ON COLUMN sales_agent.business_config.telegram_chat_terapeuta IS 'Chat do Telegram em que a terapeuta recebe os alertas dela (mapa dos alertas, 3.3). Vazio: os alertas dela vão para o chat da operação, marcados "(para a terapeuta)". Para descobrir: ela manda uma mensagem ao robô uma vez.';

COMMENT ON COLUMN sales_agent.business_config.telegram_chat_operacao IS 'Chat do Telegram da operação da Lunea, que recebe os alertas técnicos (mapa dos alertas, 3.3). Mesmo robô da terapeuta.';

COMMENT ON COLUMN sales_agent.processed_messages.midia_tipo IS 'Tipo da mídia da mensagem, como a Meta manda (image, document, audio, video, sticker, location, contacts...). Vazio em texto. Usado pela 1.7: imagem ou documento enquanto a cliente aguarda pagamento leva à conferência no banco.';
COMMENT ON FUNCTION sales_agent.caso_do_nome(text, text) IS 'Caso de um nome contra o gênero atendido pela terapeuta (business_config.genero_atendido): "fora" quando o nome é do gênero não atendido, "dois" quando serve para os dois, NULL nos outros casos. Usada pela situacao_da_conversa (nome informado) e pela fatos_e_etapa (nome do perfil do WhatsApp).';

-- Fase D da 3.18 (28/10 a 27/11/2026): preferência de horário, montagem do
-- prompt pela situação e conferência da resposta antes do envio.
COMMENT ON FUNCTION sales_agent.hora_do_texto(text) IS 'Hora escrita pela cliente ou pelo classificador ("19:00", "19h", "19h30", "7"), lida num lugar só. NULL se não for uma hora. Usada pela registrar_fatos_mensagem e pela preferencia_nova.';
COMMENT ON FUNCTION sales_agent.ultimo_dia_para_marcar(timestamp with time zone) IS 'Último dia em que se pode marcar: hoje mais o prazo máximo da terapeuta (janela_maxima_dias). Usada pela agenda_horarios, pela preferencia_nova e pela fatos_e_etapa.';
COMMENT ON FUNCTION sales_agent.corte_dos_fatos(text, timestamp with time zone) IS 'Momento a partir do qual os fatos da conversa contam: o mais recente entre o último sinal usado da cliente e agora menos validade_fatos_dias. Usada pela situacao_da_conversa e pela registrar_fatos_mensagem.';
COMMENT ON FUNCTION sales_agent.hora_no_expediente(time without time zone) IS 'Hora dita sem "da manhã" ou "da tarde/noite": de 1h a 11h59, se não cai no horário de atendimento da terapeuta e a mesma hora mais 12 cai, vale a de mais 12.';
COMMENT ON FUNCTION sales_agent.na_faixa(time without time zone, jsonb, integer) IS 'Um início (hora local) cabe na faixa de horário? Faixa: periodos (periodos_do_dia), inicio_min, inicio_antes, inicio_depois e termino_max (HH:MM), todos opcionais; o término é o início mais a duração da consulta. Faixa nula: tudo cabe. Usada pela agenda_horarios.';
COMMENT ON FUNCTION sales_agent.faixa_permite(integer, integer, jsonb, integer) IS 'Há algum início entre p_de e p_ate (minutos do dia; NULL = sem limite) que cabe na faixa, pelas regras da na_faixa? Usada pela agenda_horarios (motivo faixa_curta ou fora_do_expediente) e pela fmt_faixa.';
COMMENT ON FUNCTION sales_agent.fmt_faixa(jsonb, integer) IS 'Faixa de horário por extenso, para a SITUACAO_DA_CLIENTE ("à noite (a partir das 18h)", "com término até as 17h (início até as 15h)"), com a duração da consulta da terapeuta.';
COMMENT ON FUNCTION sales_agent.preferencia_nova(jsonb, jsonb, jsonb, timestamp with time zone) IS 'Quando ela pode ou prefere, atualizado pela classificação desta mensagem: faixa nova substitui a anterior inteira, "qualquer" limpa; mais cedo e mais tarde a partir dos horários oferecidos por último; data de início nova substitui, "qualquer" limpa, além do prazo não fica. Devolve a preferência inteira ({faixa, a_partir}). Não grava nada.';
COMMENT ON FUNCTION sales_agent.falou_de_horarios(jsonb, jsonb, text, boolean) IS 'Nesta mensagem, a cliente falou de quando pode fazer a consulta? Lê o classificador e o registro desta mensagem (registrar_fatos_mensagem). Falso fora do perfil e quando ela pediu uma hora exata livre, com o dia da semana que não bate com a data, ou com erro na agenda. Verdadeiro quando a hora exata pedida não está livre e quando ela pediu horários (perguntou, pediu mais cedo ou mais tarde, um dia, a partir de uma data), em qualquer etapa. Quando ela só disse quando pode ou prefere (período, hora de início ou de término, "qualquer"), na Chegada, na Qualificação e na Oferta; no Fechamento, só sem horário escolhido ou quando o horário escolhido não fica dentro de quando ela pode ou prefere agora (p_escolhido_cabe, calculado pela fatos_e_etapa: NULL sem horário escolhido); se fica, é a confirmação do horário escolhido. Lida pela fatos_e_etapa, que a devolve em falou_de_horarios para a montagem do prompt.';

COMMENT ON FUNCTION sales_agent.horarios_no_texto(text, timestamp with time zone) IS 'Datas com hora citadas num texto, em ordem e sem repetir. A hora vale para a data se vier depois dela, até 101 caracteres, sem outra data no meio. Não contam: hora antes da data, fim de intervalo (das 18h às 20h conta só 18h), duração (dura 2 horas, duração de 1h30) e, sem "às", "das" ou "até" antes, a hora igual à duração da consulta da terapeuta. Ano pela proxima_data. Usada pela registrar_fatos_resposta (horários oferecidos) e pela conferir_resposta.';
COMMENT ON FUNCTION sales_agent.ferramentas_da_giulia() IS 'Ferramentas da Giulia no n8n e se cada uma age (muda algo fora da conversa: Agendar Consulta, Reagendar Consulta, Gerar Cobrança, Transferir para Humano). Usada pela nomes_internos_no_texto e pela ferramenta_age. Ao criar ou renomear uma ferramenta no n8n, mudar aqui também.';
COMMENT ON FUNCTION sales_agent.ferramenta_conhecida(text) IS 'Nome da ferramenta como está na ferramentas_da_giulia, a partir do nome que o n8n devolve (com sublinhado, sem acento ou com o acento trocado). Compara sem acento, espaço nem sublinhado. NULL quando não é uma ferramenta conhecida. Usada pela ferramenta_age e pela conferir_resposta.';
COMMENT ON FUNCTION sales_agent.ferramenta_age(text) IS 'A ferramenta usada age (muda algo fora da conversa)? Pela ferramentas_da_giulia, com o nome reconhecido pela ferramenta_conhecida. Nome desconhecido conta como ferramenta que age. Usada pela conferir_resposta: depois de ferramenta que age, a regra da lista não oferecida não vale (a resposta é sobre a cobrança, a agenda ou a transferência).';
COMMENT ON FUNCTION sales_agent.nomes_internos_no_texto(text, text) IS 'Nomes internos que um texto cita, como estão escritos: palavra em maiúsculas com sublinhado (SITUACAO_DA_CLIENTE); título do prompt recebido (duas ou mais palavras seguidas em maiúsculas, como ORDEM OBRIGATÓRIA) e rótulo de uma letra e um número (C1), tirados do próprio prompt; nome de ferramenta (ferramentas_da_giulia), com espaço ou sublinhado. Usada pela conferir_resposta.';
COMMENT ON FUNCTION sales_agent.conferir_resposta(text, text, text, integer, text, text, jsonb, boolean, jsonb, timestamp with time zone) IS 'Conferência da resposta da Giulia antes do envio (3.18, fase D2). Reprova: resposta vazia (sem nenhum texto para a cliente, 12/12); nome interno (nomes_internos_no_texto); data com hora que não está na lista, no prompt recebido nem no que as ferramentas devolveram nesta resposta, nas duas tentativas (horarios_no_texto); nenhum horário da lista quando a cliente falou de horários (não vale com lista vazia nem depois de ferramenta que age — ferramenta_age). Devolve acao: enviar (aprovada, ou 2ª tentativa reprovada só por não oferecer a lista); refazer (1ª reprovação, menos depois de Transferir para Humano); mensagem_padrao (2ª reprovação por resposta vazia, nome interno ou horário fora, ou reprovação depois de transferir). Devolve também motivo_texto, para o aviso à Giulia e o alerta, e transferiu, para a Mensagem Padrão. Grava cada conferência em conferencias_resposta.';
COMMENT ON TABLE sales_agent.conferencias_resposta IS 'Registro de cada conferência da resposta da Giulia antes do envio (3.18, fase D2), feita pela conferir_resposta. Para medir no piloto quantas respostas são barradas, por quê e quantas viram mensagem padrão.';
COMMENT ON COLUMN sales_agent.conferencias_resposta.wamid IS 'Código da mensagem da cliente que a resposta atende. As duas tentativas da mesma resposta têm o mesmo código.';
COMMENT ON COLUMN sales_agent.conferencias_resposta.execucao IS 'Número da execução do n8n.';
COMMENT ON COLUMN sales_agent.conferencias_resposta.tentativa IS '1 = primeira resposta; 2 = a resposta refeita depois de uma reprovação.';
COMMENT ON COLUMN sales_agent.conferencias_resposta.motivos IS 'Por que foi reprovada: resposta_vazia, nome_interno, horario_fora_da_lista, lista_nao_oferecida. Vazio = aprovada.';
COMMENT ON COLUMN sales_agent.conferencias_resposta.acao IS 'enviar (aprovada, ou 2ª tentativa reprovada só porque não ofereceu a lista); refazer (1ª reprovação, menos depois de Transferir para Humano); mensagem_padrao (2ª reprovação por resposta vazia, nome interno ou horário fora da lista, ou reprovação depois de transferir).';
COMMENT ON COLUMN sales_agent.conferencias_resposta.detalhes IS 'nomes_internos e horarios_fora achados, ferramentas usadas e ferramentas_que_agem. Na 2ª tentativa, as ferramentas das duas tentativas.';
COMMENT ON COLUMN sales_agent.conferencias_resposta.texto IS 'A resposta reprovada (para conferir alarme falso). Não foi enviada, exceto na 2ª tentativa reprovada só porque não ofereceu a lista (acao = enviar). Vazio quando aprovada: a resposta enviada fica no CRM.';


-- 13. Permissões -----------------------------------------------------------------

-- sales_agent_api: o que a Giulia precisa no schema sales_agent
GRANT USAGE ON SCHEMA sales_agent TO sales_agent_api;

GRANT SELECT, INSERT, UPDATE, DELETE ON
  sales_agent.app_config,
  sales_agent.business_config,
  sales_agent.cobranca_tipos,
  sales_agent.cobrancas,
  sales_agent.horarios_atendimento,
  sales_agent.n8n_chat_histories
TO sales_agent_api;

-- A fila de mensagens não apaga linhas
GRANT SELECT, INSERT, UPDATE ON sales_agent.processed_messages TO sales_agent_api;

-- View: só leitura
GRANT SELECT ON sales_agent.business_config_runtime TO sales_agent_api;

GRANT USAGE, SELECT ON SEQUENCE
  sales_agent.cobrancas_id_seq,
  sales_agent.n8n_chat_histories_id_seq
TO sales_agent_api;

-- Formatação do prazo do PIX (3.15.1): só a Giulia executa
REVOKE ALL ON FUNCTION sales_agent.fmt_data_hora(timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.fmt_data_hora(timestamp with time zone) TO sales_agent_api;

-- Mudanças de situação da cobrança (3.15.2): só a Giulia executa
REVOKE ALL ON FUNCTION sales_agent.registrar_pagamento(text, timestamp with time zone, text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.registrar_pagamento(text, timestamp with time zone, text, text) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.marcar_expirada(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.marcar_expirada(text) TO sales_agent_api;

-- Regras de horário da agenda (3.15.3): só a Giulia executa
REVOKE ALL ON FUNCTION sales_agent.faixas_de_inicio(date, jsonb, integer, timestamp with time zone[], timestamp with time zone[]) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.faixas_de_inicio(date, jsonb, integer, timestamp with time zone[], timestamp with time zone[]) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.agenda_horarios(jsonb, text, timestamp with time zone, timestamp with time zone, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.agenda_horarios(jsonb, text, timestamp with time zone, timestamp with time zone, jsonb) TO sales_agent_api;

-- Fatos da conversa (3.18): a Giulia lê e acrescenta; só ela executa as funções
-- A Giulia só lê e acrescenta: o registro não é alterado nem apagado por ela.
REVOKE ALL ON sales_agent.fatos_conversa FROM anon, authenticated;
REVOKE ALL ON SEQUENCE sales_agent.fatos_conversa_id_seq FROM anon, authenticated;
GRANT SELECT, INSERT ON sales_agent.fatos_conversa TO sales_agent_api;
GRANT USAGE, SELECT ON SEQUENCE sales_agent.fatos_conversa_id_seq TO sales_agent_api;

REVOKE ALL ON FUNCTION sales_agent.dia_iso(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.dia_iso(text) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.registrar_fatos_mensagem(text, text, jsonb, jsonb, jsonb, timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.registrar_fatos_mensagem(text, text, jsonb, jsonb, jsonb, timestamp with time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.situacao_da_conversa(text, jsonb, timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.situacao_da_conversa(text, jsonb, timestamp with time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.fatos_e_etapa(text, text, jsonb, jsonb, jsonb, timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.fatos_e_etapa(text, text, jsonb, jsonb, jsonb, timestamp with time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.registrar_fatos_resposta(text, text, text, jsonb, text, timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.registrar_fatos_resposta(text, text, text, jsonb, text, timestamp with time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.periodos_do_dia() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.periodos_do_dia() TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.proxima_data(text, date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.proxima_data(text, date) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.fmt_motivo(text, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.fmt_motivo(text, integer) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.fmt_sugestoes(jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.fmt_sugestoes(jsonb) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.caso_do_nome(text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.caso_do_nome(text, text) TO sales_agent_api;

-- Preferência de horário e montagem do prompt (3.18, fase D): só a Giulia executa
REVOKE ALL ON FUNCTION sales_agent.hora_do_texto(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.hora_do_texto(text) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.ultimo_dia_para_marcar(timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.ultimo_dia_para_marcar(timestamp with time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.corte_dos_fatos(text, timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.corte_dos_fatos(text, timestamp with time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.hora_no_expediente(time without time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.hora_no_expediente(time without time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.na_faixa(time without time zone, jsonb, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.na_faixa(time without time zone, jsonb, integer) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.faixa_permite(integer, integer, jsonb, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.faixa_permite(integer, integer, jsonb, integer) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.fmt_faixa(jsonb, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.fmt_faixa(jsonb, integer) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.preferencia_nova(jsonb, jsonb, jsonb, timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.preferencia_nova(jsonb, jsonb, jsonb, timestamp with time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.falou_de_horarios(jsonb, jsonb, text, boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.falou_de_horarios(jsonb, jsonb, text, boolean) TO sales_agent_api;

-- Conferência da resposta (3.18, fase D2): a Giulia lê e acrescenta o registro;
-- não o altera nem apaga. Só ela executa as funções.
REVOKE ALL ON sales_agent.conferencias_resposta FROM anon, authenticated;
REVOKE ALL ON SEQUENCE sales_agent.conferencias_resposta_id_seq FROM anon, authenticated;
GRANT SELECT, INSERT ON sales_agent.conferencias_resposta TO sales_agent_api;
GRANT USAGE, SELECT ON SEQUENCE sales_agent.conferencias_resposta_id_seq TO sales_agent_api;

REVOKE ALL ON FUNCTION sales_agent.horarios_no_texto(text, timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.horarios_no_texto(text, timestamp with time zone) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.ferramentas_da_giulia() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.ferramentas_da_giulia() TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.ferramenta_conhecida(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.ferramenta_conhecida(text) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.ferramenta_age(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.ferramenta_age(text) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.nomes_internos_no_texto(text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.nomes_internos_no_texto(text, text) TO sales_agent_api;
REVOKE ALL ON FUNCTION sales_agent.conferir_resposta(text, text, text, integer, text, text, jsonb, boolean, jsonb, timestamp with time zone) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION sales_agent.conferir_resposta(text, text, text, integer, text, text, jsonb, boolean, jsonb, timestamp with time zone) TO sales_agent_api;

-- Base de conhecimento: o n8n lê pela API REST com a chave service_role.
-- anon e authenticated não recebem grant nesta tabela, de propósito.
GRANT SELECT, INSERT, UPDATE, DELETE ON public.knowledge_base_text TO service_role;

-- A função devolve os dados de negócio de qualquer organização e roda com
-- privilégio de dono (SECURITY DEFINER): nunca pode ficar aberta para as
-- chaves públicas (anon/authenticated).
REVOKE ALL ON FUNCTION public.get_knowledge_base(uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_knowledge_base(uuid, text) TO service_role;

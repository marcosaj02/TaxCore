CLASS zcl_txo_load_template DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Monta o modelo XLSX de carga da entidade (ROOT, CNPJ). As colunas vêm do
    " próprio adaptador de validação, então o modelo nunca fica fora de sincronia.
    "   Aba 1 (nome da entidade): somente o cabeçalho, para preencher
    "   Aba INSTRUCOES          : formato, obrigatoriedade e exemplo de cada coluna
    "   Aba DOMINIOS            : valores permitidos (UF, regime, natureza jurídica)
    " Devolve vazio se a entidade não tem adaptador.
    CLASS-METHODS build
      IMPORTING iv_entity_type TYPE string
      RETURNING VALUE(rv_xlsx) TYPE xstring.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_xl,
             c01 TYPE string, c02 TYPE string, c03 TYPE string, c04 TYPE string, c05 TYPE string,
             c06 TYPE string, c07 TYPE string, c08 TYPE string, c09 TYPE string, c10 TYPE string,
             c11 TYPE string, c12 TYPE string, c13 TYPE string, c14 TYPE string, c15 TYPE string,
             c16 TYPE string, c17 TYPE string, c18 TYPE string, c19 TYPE string, c20 TYPE string,
           END OF ty_xl,
           ty_xl_tab TYPE STANDARD TABLE OF ty_xl WITH EMPTY KEY.

    TYPES: BEGIN OF ty_info,
             format  TYPE string,
             descr   TYPE string,
             example TYPE string,
           END OF ty_info.

    CONSTANTS gc_ufs TYPE string VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    CLASS-METHODS info
      IMPORTING iv_entity      TYPE string
                iv_col         TYPE string
      RETURNING VALUE(rs_info) TYPE ty_info.

    CLASS-METHODS write_sheet
      IMPORTING io_sheet TYPE REF TO if_xco_xlsx_wa_worksheet
                it_rows  TYPE ty_xl_tab.
ENDCLASS.



CLASS ZCL_TXO_LOAD_TEMPLATE IMPLEMENTATION.


  METHOD info.
    CASE iv_col.
      WHEN 'root_cnpj'.
        IF iv_entity = 'ROOT'.
          rs_info = VALUE #( format = `Texto, 8 posições` descr = `Raiz do CNPJ: 8 caracteres A-Z e 0-9, sem máscara` example = `55555555` ).
        ELSE.
          rs_info = VALUE #( format = `Texto, 8 posições` descr = `Opcional. Se informada, deve ser o prefixo (8 primeiras posições) do CNPJ` example = `44838979` ).
        ENDIF.
      WHEN 'group_name'.
        rs_info = VALUE #( format = `Texto, até 120` descr = `Nome do grupo / agrupamento da raiz` example = `Grupo Teste` ).
      WHEN 'description'.
        IF iv_entity = 'CODELIST'.
          rs_info = VALUE #( format = `Texto, até 120` descr = `Descrição do item da lista` example = `Lucro Real` ).
        ELSE.
          rs_info = VALUE #( format = `Texto, até 255` descr = `Descrição da raiz` example = `Raiz de teste` ).
        ENDIF.
      WHEN 'profile_type'.
        rs_info = VALUE #( format = `Texto, até 20` descr = `Tipo de perfil` example = `A` ).
      WHEN 'cnpj'.
        rs_info = VALUE #( format = `Texto, 14 posições` descr = `CNPJ sem máscara (12 caracteres A-Z/0-9 + 2 dígitos verificadores). Formate a coluna como TEXTO no Excel. Na IE: CNPJ já cadastrado a que a IE pertence` example = `44838979000309` ).
      WHEN 'legal_name'.
        rs_info = VALUE #( format = `Texto, até 160` descr = `Razão social` example = `Filial 3 Ltda` ).
      WHEN 'trade_name'.
        rs_info = VALUE #( format = `Texto, até 160` descr = `Nome fantasia` example = `Filial 3` ).
      WHEN 'uf'.
        rs_info = VALUE #( format = `Texto, 2 letras` descr = `Unidade da federação (veja a aba DOMINIOS)` example = `SP` ).
      WHEN 'municipality_code'.
        rs_info = VALUE #( format = `Texto, até 7` descr = `Código IBGE do município` example = `3543402` ).
      WHEN 'cnae_main'.
        rs_info = VALUE #( format = `Texto, até 7` descr = `CNAE principal, sem pontuação` example = `7020400` ).
      WHEN 'legal_nature'.
        rs_info = VALUE #( format = `Texto, 4 dígitos` descr = `Natureza jurídica (veja a aba DOMINIOS)` example = `2062` ).
      WHEN 'tax_regime'.
        rs_info = VALUE #( format = `Texto, 2 dígitos` descr = `Regime tributário (veja a aba DOMINIOS)` example = `01` ).
      WHEN 'fiscal_email'.
        rs_info = VALUE #( format = `Texto, até 241` descr = `E-mail fiscal` example = `fiscal@empresa.com.br` ).
      WHEN 'valid_from'.
        rs_info = VALUE #( format = `Data` descr = `Início da vigência: yyyy-MM-dd ou dd/MM/yyyy` example = `2026-03-01` ).
      WHEN 'valid_to'.
        rs_info = VALUE #( format = `Data` descr = `Fim da vigência; vazio = sem fim. Não pode passar do fim da vigência da raiz` example = `2026-12-31` ).
      WHEN 'list_name'.
        rs_info = VALUE #( format = `Texto, até 30` descr = `Nome da lista (A-Z, 0-9 e _; vira maiúsculas). Ex.: TAX_REGIME, LEGAL_NATURE` example = `TAX_REGIME` ).
      WHEN 'code'.
        rs_info = VALUE #( format = `Texto, até 30` descr = `Código do item, único dentro da lista. Formate como TEXTO` example = `08` ).
      WHEN 'sort_no'.
        rs_info = VALUE #( format = `Número inteiro` descr = `Ordem de exibição (opcional)` example = `80` ).
      WHEN 'parent_code'.
        rs_info = VALUE #( format = `Texto, até 30` descr = `Código pai, para listas hierárquicas (opcional)` example = `` ).
      WHEN 'is_active'.
        rs_info = VALUE #( format = `X ou vazio` descr = `X = ativo. Vazio = ativo (padrão)` example = `X` ).
      WHEN 'state_reg'.
        rs_info = VALUE #( format = `Texto, até 20` descr = `Inscrição Estadual (máscara é removida). Obrigatória, salvo se is_exempt = X. O formato por UF ainda depende do Fiscal` example = `123456789` ).
      WHEN 'is_exempt'.
        rs_info = VALUE #( format = `X ou vazio` descr = `X = IE isenta (state_reg vazio ou ISENTO)` example = `` ).
      WHEN 'fiscal_profile'.
        rs_info = VALUE #( format = `Texto, até 40` descr = `Perfil fiscal (opcional)` example = `Contribuinte` ).
      WHEN 'municipal_reg'.
        rs_info = VALUE #( format = `Texto, até 20` descr = `Inscrição Municipal (máscara é removida). O formato por município ainda depende do Fiscal` example = `1234567` ).
      WHEN 'addr_type'.
        rs_info = VALUE #( format = `Texto, 2 letras` descr = `Tipo de endereço (veja a aba DOMINIOS). FI = fiscal: só um por vigência no mesmo CNPJ` example = `FI` ).
      WHEN 'country'.
        rs_info = VALUE #( format = `Texto, 3 letras` descr = `País. Vazio = BRA` example = `BRA` ).
      WHEN 'city'.
        rs_info = VALUE #( format = `Texto, até 60` descr = `Cidade` example = `Ribeirão Preto` ).
      WHEN 'district'.
        rs_info = VALUE #( format = `Texto, até 60` descr = `Bairro` example = `Centro` ).
      WHEN 'street'.
        rs_info = VALUE #( format = `Texto, até 60` descr = `Logradouro` example = `Rua Exemplo` ).
      WHEN 'house_no'.
        rs_info = VALUE #( format = `Texto, até 10` descr = `Número (use S/N se não houver)` example = `100` ).
      WHEN 'complement'.
        rs_info = VALUE #( format = `Texto, até 60` descr = `Complemento (opcional)` example = `Sala 2` ).
      WHEN 'postal_code'.
        rs_info = VALUE #( format = `Texto, 8 dígitos` descr = `CEP, sem máscara. Fora do formato gera só um alerta. Formate como TEXTO` example = `14000000` ).
      WHEN 'person_name'.
        rs_info = VALUE #( format = `Texto, até 160` descr = `Nome completo do responsável / signatário` example = `Maria Exemplo da Silva` ).
      WHEN 'cpf'.
        rs_info = VALUE #( format = `Texto, 11 dígitos` descr = `CPF (a máscara é removida) com dígito verificador válido. Dado pessoal (LGPD). Formate a coluna como TEXTO` example = `11144477735` ).
      WHEN 'role_code'.
        rs_info = VALUE #( format = `Texto, até 4` descr = `Função do signatário (veja a aba DOMINIOS)` example = `REPL` ).
      WHEN 'email'.
        rs_info = VALUE #( format = `Texto, até 241` descr = `E-mail (opcional; recomendado para o principal). Dado pessoal (LGPD)` example = `maria.exemplo@empresa.com.br` ).
      WHEN 'phone'.
        rs_info = VALUE #( format = `Texto, até 20` descr = `Telefone (opcional). Dado pessoal (LGPD)` example = `16999990000` ).
      WHEN 'is_primary'.
        rs_info = VALUE #( format = `X ou vazio` descr = `X = signatário principal da função. Só um principal por CNPJ, função e vigência` example = `X` ).
      WHEN 'scope_type'.
        rs_info = VALUE #( format = `Texto: GLOBAL, ROOT, CNPJ ou IE` descr = `Escopo do parâmetro (veja a aba DOMINIOS)` example = `CNPJ` ).
      WHEN 'scope_key'.
        rs_info = VALUE #( format = `Texto, até 40` descr = `Chave do escopo: ROOT = 8 caracteres; CNPJ = 14; IE = CNPJ14/UF (ex.: 44838979000147/SP); GLOBAL = vazio. Formate a coluna como TEXTO` example = `44838979000147` ).
      WHEN 'param_code'.
        rs_info = VALUE #( format = `Texto, até 40` descr = `Código do parâmetro (veja a aba DOMINIOS)` example = `ALLOW_IE_EXEMPT` ).
      WHEN 'param_value'.
        rs_info = VALUE #( format = `Texto, até 255` descr = `Valor, no formato do data_type: N número (1234 ou 12,5); B TRUE ou FALSE; D data (aaaa-mm-dd); S texto livre` example = `TRUE` ).
      WHEN 'data_type'.
        rs_info = VALUE #( format = `S, N, B ou D` descr = `Tipo do valor: S texto, N número, B booleano, D data` example = `B` ).
      WHEN 'company_code'.
        rs_info = VALUE #( format = `Texto, até 4` descr = `Código da empresa (precisa existir no cadastro de empresas)` example = `1000` ).
      WHEN 'company_name'.
        rs_info = VALUE #( format = `Texto, até 60` descr = `Nome da empresa` example = `Empresa Matriz` ).
      WHEN 'currency'.
        rs_info = VALUE #( format = `Texto, 3 a 5` descr = `Moeda (ex.: BRL)` example = `BRL` ).
      WHEN 'chart_of_accounts'.
        rs_info = VALUE #( format = `Texto, até 4` descr = `Plano de contas` example = `CAB` ).
      WHEN 'plant'.
        rs_info = VALUE #( format = `Texto, até 4` descr = `Código do centro` example = `1001` ).
      WHEN 'plant_name'.
        rs_info = VALUE #( format = `Texto, até 60` descr = `Nome do centro` example = `Centro Matriz` ).
      WHEN 'valuation_area'.
        rs_info = VALUE #( format = `Texto, até 4` descr = `Área de avaliação` example = `1001` ).
      WHEN 'controlling_area'.
        rs_info = VALUE #( format = `Texto, até 4` descr = `Área de controladoria` example = `1000` ).
      WHEN 'cost_center'.
        rs_info = VALUE #( format = `Texto, até 10` descr = `Centro de custo` example = `CC1000` ).
      WHEN 'cost_center_name'.
        rs_info = VALUE #( format = `Texto, até 40` descr = `Nome do centro de custo` example = `Administrativo` ).
      WHEN 'profit_center'.
        rs_info = VALUE #( format = `Texto, até 10` descr = `Centro de lucro (opcional)` example = `PC1000` ).
      WHEN 'gl_account'.
        rs_info = VALUE #( format = `Texto, até 10` descr = `Conta contábil` example = `1110000` ).
      WHEN 'gl_name'.
        rs_info = VALUE #( format = `Texto, até 40` descr = `Nome da conta` example = `Caixa` ).
      WHEN 'account_group'.
        rs_info = VALUE #( format = `Texto, até 4` descr = `Grupo de contas (opcional)` example = `ATIV` ).
      WHEN 'is_blocked'.
        rs_info = VALUE #( format = `X ou vazio` descr = `X = conta bloqueada (não entra em vínculo novo)` example = `` ).
      WHEN 'fiscal_unit'.
        rs_info = VALUE #( format = `Texto, até 4` descr = `Unidade fiscal (opcional)` example = `0001` ).
      WHEN 'ledger'.
        rs_info = VALUE #( format = `Texto, até 2` descr = `Ledger (veja a aba DOMINIOS)` example = `0L` ).
      WHEN 'action'.
        rs_info = VALUE #( format = `Texto` descr = `Vazio ou CREATE. A carga só cria; qualquer outro valor é erro` example = `CREATE` ).
    ENDCASE.
  ENDMETHOD.


  METHOD write_sheet.
    DATA(lo_pattern) = xco_cp_xlsx_selection=>pattern_builder->simple_from_to( )->get_pattern( ).
    io_sheet->select( lo_pattern )->row_stream( )->operation->write_from( REF #( it_rows ) )->execute( ).
  ENDMETHOD.


  METHOD build.
    DATA(lo_adapter) = zcl_txo_load_validator=>adapter_for( iv_entity_type ).
    IF lo_adapter IS NOT BOUND.
      RETURN.
    ENDIF.

    DATA(lv_entity) = to_upper( iv_entity_type ).
    DATA(lt_cols)   = lo_adapter->get_columns( ).

    DATA(lo_write) = xco_cp_xlsx=>document->empty( )->write_access( ).
    DATA(lo_book)  = lo_write->get_workbook( ).

    " ---------- Aba 1: dados (somente cabeçalho) ----------
    DATA lt_data TYPE ty_xl_tab.
    APPEND INITIAL LINE TO lt_data ASSIGNING FIELD-SYMBOL(<ls_head>).
    LOOP AT lt_cols INTO DATA(ls_col).
      ASSIGN COMPONENT sy-tabix OF STRUCTURE <ls_head> TO FIELD-SYMBOL(<lv_head>).
      IF sy-subrc = 0.
        <lv_head> = ls_col-name.
      ENDIF.
    ENDLOOP.

    DATA(lo_sheet1) = lo_book->worksheet->at_position( 1 ).
    lo_sheet1->set_name( lv_entity ).
    write_sheet( io_sheet = lo_sheet1 it_rows = lt_data ).

    " ---------- Aba INSTRUCOES ----------
    DATA lt_ins TYPE ty_xl_tab.
    APPEND VALUE #( c01 = `coluna` c02 = `obrigatória` c03 = `formato` c04 = `descrição` c05 = `exemplo` ) TO lt_ins.
    LOOP AT lt_cols INTO ls_col.
      DATA(ls_info) = info( iv_entity = lv_entity iv_col = ls_col-name ).
      APPEND VALUE #( c01 = ls_col-name
                      c02 = COND #( WHEN ls_col-required = abap_true THEN `Sim` ELSE `Não` )
                      c03 = ls_info-format
                      c04 = ls_info-descr
                      c05 = ls_info-example ) TO lt_ins.
    ENDLOOP.
    APPEND VALUE #( ) TO lt_ins.
    APPEND VALUE #( c01 = `Regras gerais` ) TO lt_ins.
    APPEND VALUE #( c01 = `1. Preencha a primeira aba. A linha 1 é o cabeçalho e não deve ser alterada.` ) TO lt_ins.
    APPEND VALUE #( c01 = `2. Datas: yyyy-MM-dd ou dd/MM/yyyy.` ) TO lt_ins.
    APPEND VALUE #( c01 = `3. Formate como TEXTO as colunas de CNPJ, raiz, município, CNAE e códigos (evita perder zeros à esquerda).` ) TO lt_ins.
    APPEND VALUE #( c01 = `4. A carga só cria registros: o que já existe é recusado.` ) TO lt_ins.
    APPEND VALUE #( c01 = `5. Limite de 1.000 linhas por arquivo.` ) TO lt_ins.
    APPEND VALUE #( c01 = `6. Sem a coluna valid_from o arquivo só pode ser validado, não efetivado.` ) TO lt_ins.

    DATA(lo_sheet2) = lo_book->add_new_sheet( iv_name = `INSTRUCOES` ).
    write_sheet( io_sheet = lo_sheet2 it_rows = lt_ins ).

    " ---------- Aba DOMINIOS ----------
    DATA lt_dom TYPE ty_xl_tab.
    IF lv_entity = 'CNPJ' OR lv_entity = 'IE' OR lv_entity = 'ADDR' OR lv_entity = 'SIGNAT' OR lv_entity = 'PARAM' OR lv_entity = 'ACCLINK'.
      APPEND VALUE #( c01 = `lista` c02 = `código` c03 = `descrição` ) TO lt_dom.

      SPLIT gc_ufs AT ` ` INTO TABLE DATA(lt_ufs).
      LOOP AT lt_ufs INTO DATA(lv_uf).
        APPEND VALUE #( c01 = `UF` c02 = lv_uf ) TO lt_dom.
      ENDLOOP.

      SELECT list_name, code, description
        FROM ztxo_codelist
        WHERE is_active = 'X'
          AND list_name IN ( 'TAX_REGIME', 'LEGAL_NATURE', 'ADDR_TYPE', 'SIGNAT_ROLE', 'SCOPE_TYPE', 'PARAM_DTYPE', 'PARAM_CODE', 'LEDGER' )
        ORDER BY list_name, sort_no
        INTO TABLE @DATA(lt_codes).
      LOOP AT lt_codes INTO DATA(ls_code).
        APPEND VALUE #( c01 = CONV string( ls_code-list_name )
                        c02 = CONV string( ls_code-code )
                        c03 = CONV string( ls_code-description ) ) TO lt_dom.
      ENDLOOP.
    ELSE.
      APPEND VALUE #( c01 = `Esta entidade não tem listas de valores.` ) TO lt_dom.
    ENDIF.

    DATA(lo_sheet3) = lo_book->add_new_sheet( iv_name = `DOMINIOS` ).
    write_sheet( io_sheet = lo_sheet3 it_rows = lt_dom ).

    rv_xlsx = lo_write->get_file_content( ).
  ENDMETHOD.
ENDCLASS.

CLASS zcl_txo_codelist_load DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.



CLASS ZCL_TXO_CODELIST_LOAD IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    " Carga inicial de ZTXO_CODELIST (ET, cap. 4.6).
    " - LEGAL_NATURE: Tabela de Natureza Jurídica 2021 (Concla/IBGE), 92 códigos.
    "                 O código é gravado com 4 dígitos, sem hífen (ex.: 206-2 -> 2062).
    " - TAX_REGIME  : PROPOSTA a validar com o Fiscal (não há lista oficial única).
    " Idempotente: registros já existentes (lista + código) são ignorados.
    TYPES: BEGIN OF ty_item,
             list_name TYPE c LENGTH 30,
             code      TYPE c LENGTH 30,
             descr     TYPE c LENGTH 120,
           END OF ty_item.

    DATA lt_items TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.

    lt_items = VALUE #(
      " ---- Tipo de endereço (PROPOSTA a validar com o Fiscal; FI é o código citado na ET) ----
      ( list_name = 'ADDR_TYPE' code = 'FI' descr = 'Fiscal' )
      ( list_name = 'ADDR_TYPE' code = 'CO' descr = 'Comercial' )
      ( list_name = 'ADDR_TYPE' code = 'CB' descr = 'Cobrança' )

      " ---- Função do signatário (PROPOSTA a validar com o Fiscal) ----
      ( list_name = 'SIGNAT_ROLE' code = 'REPL' descr = 'Representante legal' )
      ( list_name = 'SIGNAT_ROLE' code = 'RESP' descr = 'Responsável fiscal' )
      ( list_name = 'SIGNAT_ROLE' code = 'CONT' descr = 'Contador' )
      ( list_name = 'SIGNAT_ROLE' code = 'PROC' descr = 'Procurador' )

      " ---- Parâmetros fiscais: escopos, tipos de dado e códigos (PROPOSTA a validar com o Fiscal) ----
      ( list_name = 'SCOPE_TYPE'  code = 'GLOBAL' descr = 'Global (vale para todos)' )
      ( list_name = 'SCOPE_TYPE'  code = 'ROOT'   descr = 'Raiz de CNPJ (8 posições)' )
      ( list_name = 'SCOPE_TYPE'  code = 'CNPJ'   descr = 'CNPJ / Estabelecimento (14 posições)' )
      ( list_name = 'SCOPE_TYPE'  code = 'IE'     descr = 'Inscrição Estadual (CNPJ14/UF)' )
      ( list_name = 'PARAM_DTYPE' code = 'S'      descr = 'Texto' )
      ( list_name = 'PARAM_DTYPE' code = 'N'      descr = 'Número' )
      ( list_name = 'PARAM_DTYPE' code = 'B'      descr = 'Booleano (TRUE/FALSE)' )
      ( list_name = 'PARAM_DTYPE' code = 'D'      descr = 'Data' )
      ( list_name = 'PARAM_CODE'  code = 'ALLOW_IE_EXEMPT' descr = 'Permitir IE isenta (booleano)' )
      ( list_name = 'LEDGER'      code = '0L'     descr = 'Ledger principal (0L)' )
      ( list_name = 'PARAM_CODE'  code = 'AUTH_ENFORCE' descr = 'Exigir autorização real (booleano, global)' )
      ( list_name = 'PARAM_CODE'  code = 'REQUIRE_APPROVAL_ON_ACTIVATE' descr = 'Entidades que exigem aprovação ao ativar (lista)' )
      ( list_name = 'PARAM_CRITICAL' code = 'AUTH_ENFORCE' descr = 'Parâmetro crítico: só vale depois de aprovado' )
      ( list_name = 'PARAM_CRITICAL' code = 'REQUIRE_APPROVAL_ON_ACTIVATE' descr = 'Parâmetro crítico: só vale depois de aprovado' )

      " ---- Regime tributário (proposta) ----
      ( list_name = 'TAX_REGIME' code = '01' descr = 'Lucro Real' )
      ( list_name = 'TAX_REGIME' code = '02' descr = 'Lucro Presumido' )
      ( list_name = 'TAX_REGIME' code = '03' descr = 'Lucro Arbitrado' )
      ( list_name = 'TAX_REGIME' code = '04' descr = 'Simples Nacional' )
      ( list_name = 'TAX_REGIME' code = '05' descr = 'Simples Nacional - MEI (Microempreendedor Individual)' )
      ( list_name = 'TAX_REGIME' code = '06' descr = 'Imune' )
      ( list_name = 'TAX_REGIME' code = '07' descr = 'Isenta' )

      " ---- Natureza jurídica 2021: 1 - Administração Pública ----
      ( list_name = 'LEGAL_NATURE' code = '1015' descr = 'Órgão Público do Poder Executivo Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1023' descr = 'Órgão Público do Poder Executivo Estadual ou do Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1031' descr = 'Órgão Público do Poder Executivo Municipal' )
      ( list_name = 'LEGAL_NATURE' code = '1040' descr = 'Órgão Público do Poder Legislativo Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1058' descr = 'Órgão Público do Poder Legislativo Estadual ou do Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1066' descr = 'Órgão Público do Poder Legislativo Municipal' )
      ( list_name = 'LEGAL_NATURE' code = '1074' descr = 'Órgão Público do Poder Judiciário Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1082' descr = 'Órgão Público do Poder Judiciário Estadual' )
      ( list_name = 'LEGAL_NATURE' code = '1104' descr = 'Autarquia Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1112' descr = 'Autarquia Estadual ou do Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1120' descr = 'Autarquia Municipal' )
      ( list_name = 'LEGAL_NATURE' code = '1139' descr = 'Fundação Pública de Direito Público Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1147' descr = 'Fundação Pública de Direito Público Estadual ou do Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1155' descr = 'Fundação Pública de Direito Público Municipal' )
      ( list_name = 'LEGAL_NATURE' code = '1163' descr = 'Órgão Público Autônomo Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1171' descr = 'Órgão Público Autônomo Estadual ou do Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1180' descr = 'Órgão Público Autônomo Municipal' )
      ( list_name = 'LEGAL_NATURE' code = '1198' descr = 'Comissão Polinacional' )
      ( list_name = 'LEGAL_NATURE' code = '1210' descr = 'Consórcio Público de Direito Público (Associação Pública)' )
      ( list_name = 'LEGAL_NATURE' code = '1228' descr = 'Consórcio Público de Direito Privado' )
      ( list_name = 'LEGAL_NATURE' code = '1236' descr = 'Estado ou Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1244' descr = 'Município' )
      ( list_name = 'LEGAL_NATURE' code = '1252' descr = 'Fundação Pública de Direito Privado Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1260' descr = 'Fundação Pública de Direito Privado Estadual ou do Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1279' descr = 'Fundação Pública de Direito Privado Municipal' )
      ( list_name = 'LEGAL_NATURE' code = '1287' descr = 'Fundo Público da Administração Indireta Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1295' descr = 'Fundo Público da Administração Indireta Estadual ou do Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1309' descr = 'Fundo Público da Administração Indireta Municipal' )
      ( list_name = 'LEGAL_NATURE' code = '1317' descr = 'Fundo Público da Administração Direta Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1325' descr = 'Fundo Público da Administração Direta Estadual ou do Distrito Federal' )
      ( list_name = 'LEGAL_NATURE' code = '1333' descr = 'Fundo Público da Administração Direta Municipal' )
      ( list_name = 'LEGAL_NATURE' code = '1341' descr = 'União' )

      " ---- 2 - Entidades Empresariais ----
      ( list_name = 'LEGAL_NATURE' code = '2011' descr = 'Empresa Pública' )
      ( list_name = 'LEGAL_NATURE' code = '2038' descr = 'Sociedade de Economia Mista' )
      ( list_name = 'LEGAL_NATURE' code = '2046' descr = 'Sociedade Anônima Aberta' )
      ( list_name = 'LEGAL_NATURE' code = '2054' descr = 'Sociedade Anônima Fechada' )
      ( list_name = 'LEGAL_NATURE' code = '2062' descr = 'Sociedade Empresária Limitada' )
      ( list_name = 'LEGAL_NATURE' code = '2070' descr = 'Sociedade Empresária em Nome Coletivo' )
      ( list_name = 'LEGAL_NATURE' code = '2089' descr = 'Sociedade Empresária em Comandita Simples' )
      ( list_name = 'LEGAL_NATURE' code = '2097' descr = 'Sociedade Empresária em Comandita por Ações' )
      ( list_name = 'LEGAL_NATURE' code = '2127' descr = 'Sociedade em Conta de Participação' )
      ( list_name = 'LEGAL_NATURE' code = '2135' descr = 'Empresário (Individual)' )
      ( list_name = 'LEGAL_NATURE' code = '2143' descr = 'Cooperativa' )
      ( list_name = 'LEGAL_NATURE' code = '2151' descr = 'Consórcio de Sociedades' )
      ( list_name = 'LEGAL_NATURE' code = '2160' descr = 'Grupo de Sociedades' )
      ( list_name = 'LEGAL_NATURE' code = '2178' descr = 'Estabelecimento, no Brasil, de Sociedade Estrangeira' )
      ( list_name = 'LEGAL_NATURE' code = '2194' descr = 'Estabelecimento, no Brasil, de Empresa Binacional Argentino-Brasileira' )
      ( list_name = 'LEGAL_NATURE' code = '2216' descr = 'Empresa Domiciliada no Exterior' )
      ( list_name = 'LEGAL_NATURE' code = '2224' descr = 'Clube/Fundo de Investimento' )
      ( list_name = 'LEGAL_NATURE' code = '2232' descr = 'Sociedade Simples Pura' )
      ( list_name = 'LEGAL_NATURE' code = '2240' descr = 'Sociedade Simples Limitada' )
      ( list_name = 'LEGAL_NATURE' code = '2259' descr = 'Sociedade Simples em Nome Coletivo' )
      ( list_name = 'LEGAL_NATURE' code = '2267' descr = 'Sociedade Simples em Comandita Simples' )
      ( list_name = 'LEGAL_NATURE' code = '2275' descr = 'Empresa Binacional' )
      ( list_name = 'LEGAL_NATURE' code = '2283' descr = 'Consórcio de Empregadores' )
      ( list_name = 'LEGAL_NATURE' code = '2291' descr = 'Consórcio Simples' )
      ( list_name = 'LEGAL_NATURE' code = '2305' descr = 'Empresa Individual de Responsabilidade Limitada (de Natureza Empresária)' )
      ( list_name = 'LEGAL_NATURE' code = '2313' descr = 'Empresa Individual de Responsabilidade Limitada (de Natureza Simples)' )
      ( list_name = 'LEGAL_NATURE' code = '2321' descr = 'Sociedade Unipessoal de Advogados' )
      ( list_name = 'LEGAL_NATURE' code = '2330' descr = 'Cooperativas de Consumo' )
      ( list_name = 'LEGAL_NATURE' code = '2348' descr = 'Empresa Simples de Inovação - Inova Simples' )
      ( list_name = 'LEGAL_NATURE' code = '2356' descr = 'Investidor Não Residente' )

      " ---- 3 - Entidades sem Fins Lucrativos ----
      ( list_name = 'LEGAL_NATURE' code = '3034' descr = 'Serviço Notarial e Registral (Cartório)' )
      ( list_name = 'LEGAL_NATURE' code = '3069' descr = 'Fundação Privada' )
      ( list_name = 'LEGAL_NATURE' code = '3077' descr = 'Serviço Social Autônomo' )
      ( list_name = 'LEGAL_NATURE' code = '3085' descr = 'Condomínio Edilício' )
      ( list_name = 'LEGAL_NATURE' code = '3107' descr = 'Comissão de Conciliação Prévia' )
      ( list_name = 'LEGAL_NATURE' code = '3115' descr = 'Entidade de Mediação e Arbitragem' )
      ( list_name = 'LEGAL_NATURE' code = '3131' descr = 'Entidade Sindical' )
      ( list_name = 'LEGAL_NATURE' code = '3204' descr = 'Estabelecimento, no Brasil, de Fundação ou Associação Estrangeiras' )
      ( list_name = 'LEGAL_NATURE' code = '3212' descr = 'Fundação ou Associação Domiciliada no Exterior' )
      ( list_name = 'LEGAL_NATURE' code = '3220' descr = 'Organização Religiosa' )
      ( list_name = 'LEGAL_NATURE' code = '3239' descr = 'Comunidade Indígena' )
      ( list_name = 'LEGAL_NATURE' code = '3247' descr = 'Fundo Privado' )
      ( list_name = 'LEGAL_NATURE' code = '3255' descr = 'Órgão de Direção Nacional de Partido Político' )
      ( list_name = 'LEGAL_NATURE' code = '3263' descr = 'Órgão de Direção Regional de Partido Político' )
      ( list_name = 'LEGAL_NATURE' code = '3271' descr = 'Órgão de Direção Local de Partido Político' )
      ( list_name = 'LEGAL_NATURE' code = '3280' descr = 'Comitê Financeiro de Partido Político' )
      ( list_name = 'LEGAL_NATURE' code = '3298' descr = 'Frente Plebiscitária ou Referendária' )
      ( list_name = 'LEGAL_NATURE' code = '3301' descr = 'Organização Social (OS)' )
      ( list_name = 'LEGAL_NATURE' code = '3310' descr = 'Demais Condomínios' )
      ( list_name = 'LEGAL_NATURE' code = '3328' descr = 'Plano de Benefícios de Previdência Complementar Fechada' )
      ( list_name = 'LEGAL_NATURE' code = '3999' descr = 'Associação Privada' )

      " ---- 4 - Pessoas Físicas ----
      ( list_name = 'LEGAL_NATURE' code = '4014' descr = 'Empresa Individual Imobiliária' )
      ( list_name = 'LEGAL_NATURE' code = '4022' descr = 'Segurado Especial' )
      ( list_name = 'LEGAL_NATURE' code = '4081' descr = 'Contribuinte individual' )
      ( list_name = 'LEGAL_NATURE' code = '4090' descr = 'Candidato a Cargo Político Eletivo' )
      ( list_name = 'LEGAL_NATURE' code = '4111' descr = 'Leiloeiro' )
      ( list_name = 'LEGAL_NATURE' code = '4120' descr = 'Produtor Rural (Pessoa Física)' )

      " ---- 5 - Organizações Internacionais e Outras Instituições Extraterritoriais ----
      ( list_name = 'LEGAL_NATURE' code = '5010' descr = 'Organização Internacional' )
      ( list_name = 'LEGAL_NATURE' code = '5029' descr = 'Representação Diplomática Estrangeira' )
      ( list_name = 'LEGAL_NATURE' code = '5037' descr = 'Outras Instituições Extraterritoriais' ) ).

    DATA lv_ts       TYPE timestampl.
    DATA lv_exists   TYPE abap_boolean.
    DATA lv_uuid     TYPE sysuuid_x16.
    DATA ls_row      TYPE ztxo_codelist.
    DATA lv_sort     TYPE i.
    DATA lv_inserted TYPE i.
    DATA lv_skipped  TYPE i.

    GET TIME STAMP FIELD lv_ts.
    DATA(lv_user) = cl_abap_context_info=>get_user_technical_name( ).

    LOOP AT lt_items INTO DATA(ls_item).
      lv_sort = lv_sort + 10.

      CLEAR lv_exists.
      SELECT SINGLE @abap_true
        FROM ztxo_codelist
        WHERE list_name = @ls_item-list_name
          AND code      = @ls_item-code
        INTO @lv_exists.
      IF lv_exists = abap_true.
        lv_skipped = lv_skipped + 1.
        CONTINUE.
      ENDIF.

      TRY.
          lv_uuid = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error INTO DATA(lx_uuid).
          out->write( |Erro ao gerar UUID: { lx_uuid->get_text( ) }| ).
          RETURN.
      ENDTRY.

      CLEAR ls_row.
      ls_row-cl_uuid               = lv_uuid.
      ls_row-list_name             = ls_item-list_name.
      ls_row-code                  = ls_item-code.
      ls_row-description           = ls_item-descr.
      ls_row-sort_no               = lv_sort.
      ls_row-is_active             = abap_true.
      ls_row-created_by            = lv_user.
      ls_row-created_at            = lv_ts.
      ls_row-last_changed_by       = lv_user.
      ls_row-last_changed_at       = lv_ts.
      ls_row-local_last_changed_at = lv_ts.

      INSERT ztxo_codelist FROM @ls_row.
      IF sy-subrc = 0.
        lv_inserted = lv_inserted + 1.
      ENDIF.
    ENDLOOP.

    COMMIT WORK.

    out->write( |Carga concluída: { lv_inserted } inseridos, { lv_skipped } já existiam.| ).
  ENDMETHOD.
ENDCLASS.

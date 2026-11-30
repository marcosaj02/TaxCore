CLASS zcl_txo_status DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " ET 11.2: ativar CNPJ/Raiz/IE/IM/endereço/signatário exige aprovação conforme o parâmetro
    " REQUIRE_APPROVAL_ON_ACTIVATE (escopo GLOBAL, tipo texto). O valor é a lista das entidades
    " que exigem aprovação, separadas por vírgula: ROOT, CNPJ, IE, IM, ADDR, SIGNAT, ORGMAP, ACCLINK.
    " Sem o parâmetro, vale o padrão da ET: ROOT e CNPJ exigem; as demais, não.
    CONSTANTS gc_default_list TYPE string VALUE `ROOT,CNPJ,IE,IM,ADDR,SIGNAT,ORGMAP`.

    " Devolve 'N' (novo, aguarda aprovação) ou 'A' (ativo direto) para a entidade informada.
    CLASS-METHODS initial
      IMPORTING iv_entity        TYPE clike
      RETURNING VALUE(rv_status) TYPE ztxo_cnpj-status.

    " Parâmetro marcado como crítico na lista técnica PARAM_CRITICAL (ET 11.2): só vale depois de aprovado.
    CLASS-METHODS is_critical_param
      IMPORTING iv_code        TYPE clike
      RETURNING VALUE(rv_crit) TYPE abap_boolean.

    CLASS-METHODS requires_approval
      IMPORTING iv_entity        TYPE clike
      RETURNING VALUE(rv_req)    TYPE abap_boolean.
ENDCLASS.


CLASS zcl_txo_status IMPLEMENTATION.

  METHOD requires_approval.
    DATA lv_value TYPE string.
    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
    DATA lv_init TYPE d.

    SELECT param_value
      FROM ztxo_param
      WHERE scope_type = 'GLOBAL'
        AND param_code = 'REQUIRE_APPROVAL_ON_ACTIVATE'
        AND valid_from <= @lv_today
        AND ( valid_to = @lv_init OR valid_to >= @lv_today )
        AND status = 'A'
      ORDER BY valid_from DESCENDING
      INTO @lv_value UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc <> 0.
      lv_value = gc_default_list.
    ENDIF.

    DATA(lv_list)   = |,{ to_upper( replace( val = lv_value sub = ` ` with = `` occ = 0 ) ) },|.
    DATA(lv_entity) = |,{ to_upper( condense( CONV string( iv_entity ) ) ) },|.
    " Só as entidades com fluxo de aprovação podem nascer N; as demais (cadastros de apoio) nascem A.
    IF find( val = `,ROOT,CNPJ,IE,IM,ADDR,SIGNAT,ORGMAP,ACCLINK,` sub = lv_entity ) < 0.
      rv_req = abap_false.
      RETURN.
    ENDIF.
    rv_req = xsdbool( find( val = lv_list sub = lv_entity ) >= 0 ).
  ENDMETHOD.


  METHOD is_critical_param.
    DATA lv_code30 TYPE c LENGTH 30.
    lv_code30 = to_upper( condense( CONV string( iv_code ) ) ).
    SELECT SINGLE @abap_true
      FROM ztxo_codelist
      WHERE list_name = 'PARAM_CRITICAL' AND code = @lv_code30 AND is_active = 'X'
      INTO @rv_crit.
    IF sy-subrc <> 0.
      rv_crit = abap_false.
    ENDIF.
  ENDMETHOD.


  METHOD initial.
    rv_status = COND #( WHEN requires_approval( iv_entity ) = abap_true THEN 'N' ELSE 'A' ).
  ENDMETHOD.

ENDCLASS.


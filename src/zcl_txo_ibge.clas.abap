CLASS zcl_txo_ibge DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " ORG-VAL-023: município pertence à UF informada (os 2 primeiros dígitos do código IBGE
    " são o código da UF) e, quando a lista IBGE_MUN foi carregada, existe nela.
    " Devolve o motivo do problema (vazio = ok).
    CLASS-METHODS problem
      IMPORTING iv_uf          TYPE clike
                iv_code        TYPE clike
      RETURNING VALUE(rv_text) TYPE string.

    " ORG-VAL-012: formato da IE por UF. O Fiscal cadastra, na lista técnica IE_FORMAT, uma
    " linha por UF (código = UF, descrição = expressão regular da IE sem máscara).
    " Sem linha para a UF, não há conferência de formato.
    CLASS-METHODS ie_problem
      IMPORTING iv_uf          TYPE clike
                iv_reg         TYPE clike
      RETURNING VALUE(rv_text) TYPE string.

    " Lista controlada: o código existe e está ativo?
    CLASS-METHODS code_in_list
      IMPORTING iv_list         TYPE clike
                iv_code         TYPE clike
      RETURNING VALUE(rv_found) TYPE abap_boolean.

    " Formato da IM por município (lista IM_FORMAT: código = IBGE, descrição = expressão regular).
    CLASS-METHODS im_problem
      IMPORTING iv_municipality TYPE clike
                iv_reg          TYPE clike
      RETURNING VALUE(rv_text)  TYPE string.

    " Business place da empresa já vinculado a OUTRO CNPJ numa vigência que se sobrepõe?
    CLASS-METHODS business_place_taken
      IMPORTING iv_company      TYPE clike
                iv_bp           TYPE clike
                iv_map_uuid     TYPE sysuuid_x16
                iv_cnpj_uuid    TYPE sysuuid_x16
                iv_from         TYPE d
                iv_to           TYPE d
      RETURNING VALUE(rv_taken) TYPE abap_boolean.

    " A lista (ex.: CNAE, IBGE_MUN) foi carregada? Só então a conferência por lista passa a valer.
    CLASS-METHODS list_loaded
      IMPORTING iv_list          TYPE clike
      RETURNING VALUE(rv_loaded) TYPE abap_boolean.

    CLASS-METHODS uf_code
      IMPORTING iv_uf          TYPE clike
      RETURNING VALUE(rv_code) TYPE string.
ENDCLASS.


CLASS zcl_txo_ibge IMPLEMENTATION.

  METHOD code_in_list.
    DATA lv_l TYPE c LENGTH 30.
    DATA lv_c TYPE c LENGTH 30.
    lv_l = iv_list.
    lv_c = iv_code.
    SELECT COUNT( * ) FROM ztxo_codelist
      WHERE list_name = @lv_l AND code = @lv_c AND is_active = 'X'
      INTO @DATA(lv_n).
    rv_found = xsdbool( lv_n > 0 ).
  ENDMETHOD.


  METHOD im_problem.
    DATA lv_m TYPE c LENGTH 30.
    lv_m = condense( CONV string( iv_municipality ) ).
    SELECT SINGLE description FROM ztxo_codelist
      WHERE list_name = 'IM_FORMAT' AND code = @lv_m AND is_active = 'X'
      INTO @DATA(lv_regex).
    IF sy-subrc <> 0 OR lv_regex IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        IF NOT matches( val = condense( CONV string( iv_reg ) ) pcre = condense( lv_regex ) ).
          rv_text = `IM fora do formato do município.`.
        ENDIF.
      CATCH cx_sy_regex.
        CLEAR rv_text.
    ENDTRY.
  ENDMETHOD.


  METHOD business_place_taken.
    DATA lv_c4 TYPE c LENGTH 4.
    DATA lv_b4 TYPE c LENGTH 4.
    DATA lv_none TYPE d.
    lv_c4 = iv_company.
    lv_b4 = iv_bp.
    DATA(lv_hi) = COND d( WHEN iv_to IS INITIAL THEN '99991231' ELSE iv_to ).
    SELECT COUNT( * ) FROM ztxo_orgmap
      WHERE company_code   = @lv_c4
        AND business_place = @lv_b4
        AND map_uuid      <> @iv_map_uuid
        AND cnpj_uuid     <> @iv_cnpj_uuid
        AND ( status = 'N' OR status = 'V' OR status = 'A' )
        AND valid_from    <= @lv_hi
        AND ( valid_to = @lv_none OR valid_to >= @iv_from )
      INTO @DATA(lv_n).
    rv_taken = xsdbool( lv_n > 0 ).
  ENDMETHOD.


  METHOD list_loaded.
    DATA lv_l TYPE c LENGTH 30.
    lv_l = iv_list.
    SELECT COUNT( * ) FROM ztxo_codelist WHERE list_name = @lv_l AND is_active = 'X' INTO @DATA(lv_n).
    rv_loaded = xsdbool( lv_n > 0 ).
  ENDMETHOD.


  METHOD uf_code.
    DATA(lv_map) = `,RO=11,AC=12,AM=13,RR=14,PA=15,AP=16,TO=17,MA=21,PI=22,CE=23,RN=24,PB=25,PE=26,AL=27,SE=28,BA=29,` &&
                   `MG=31,ES=32,RJ=33,SP=35,PR=41,SC=42,RS=43,MS=50,MT=51,GO=52,DF=53,`.
    DATA(lv_key) = |,{ to_upper( condense( CONV string( iv_uf ) ) ) }=|.
    DATA(lv_pos) = find( val = lv_map sub = lv_key ).
    IF lv_pos >= 0.
      rv_code = substring( val = lv_map off = lv_pos + strlen( lv_key ) len = 2 ).
    ENDIF.
  ENDMETHOD.


  METHOD problem.
    DATA(lv_code) = condense( CONV string( iv_code ) ).
    IF lv_code IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lv_uf_code) = uf_code( iv_uf ).
    IF lv_uf_code IS NOT INITIAL AND substring( val = lv_code off = 0 len = 2 ) <> lv_uf_code.
      rv_text = `Município não pertence à UF.`.
      RETURN.
    ENDIF.

    " Lista oficial (carga inicial): só confere se ela existir
    SELECT COUNT( * ) FROM ztxo_codelist WHERE list_name = 'IBGE_MUN' AND is_active = 'X' INTO @DATA(lv_n).
    IF lv_n > 0.
      DATA lv_c30 TYPE c LENGTH 30.
      lv_c30 = lv_code.
      SELECT COUNT( * ) FROM ztxo_codelist
        WHERE list_name = 'IBGE_MUN' AND code = @lv_c30 AND is_active = 'X'
        INTO @DATA(lv_hit).
      IF lv_hit = 0.
        rv_text = `Município fora da lista IBGE.`.
      ENDIF.
    ENDIF.
  ENDMETHOD.


  METHOD ie_problem.
    DATA lv_uf TYPE c LENGTH 30.
    lv_uf = to_upper( condense( CONV string( iv_uf ) ) ).
    SELECT SINGLE description FROM ztxo_codelist
      WHERE list_name = 'IE_FORMAT' AND code = @lv_uf AND is_active = 'X'
      INTO @DATA(lv_regex).
    IF sy-subrc <> 0 OR lv_regex IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        IF NOT matches( val = condense( CONV string( iv_reg ) ) pcre = condense( lv_regex ) ).
          rv_text = `IE fora do formato da UF.`.
        ENDIF.
      CATCH cx_sy_regex.
        " expressão cadastrada com erro: não bloqueia o usuário
        CLEAR rv_text.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


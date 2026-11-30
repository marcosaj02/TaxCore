CLASS zcl_txo_param_resolver DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES: BEGIN OF ty_result,
             found TYPE abap_boolean,   " existe parâmetro vigente em algum escopo?
             value TYPE abap_boolean,   " valor resolvido (TRUE = abap_true)
             scope TYPE string,         " escopo que decidiu: IE, CNPJ, ROOT ou GLOBAL
           END OF ty_result.

    " Resolve um parâmetro booleano (data_type B) para um CNPJ, UF e data.
    " Precedência: o escopo mais específico vence (IE > CNPJ > ROOT > GLOBAL). Só entram
    " parâmetros vigentes na data e com status N, V ou A. Sem parâmetro: found = abap_false.
    CLASS-METHODS resolve
      IMPORTING iv_code          TYPE clike
                iv_cnpj          TYPE clike
                iv_uf            TYPE clike OPTIONAL
                iv_date          TYPE d OPTIONAL
      RETURNING VALUE(rs_result) TYPE ty_result.

    " Atalho: TRUE só se existe parâmetro vigente e ele vale TRUE.
    " Sem parâmetro cadastrado, devolve abap_false (padrão restritivo da ET).
    CLASS-METHODS get_boolean
      IMPORTING iv_code         TYPE clike
                iv_cnpj         TYPE clike
                iv_uf           TYPE clike OPTIONAL
                iv_date         TYPE d OPTIONAL
      RETURNING VALUE(rv_value) TYPE abap_boolean.
ENDCLASS.


CLASS zcl_txo_param_resolver IMPLEMENTATION.

  METHOD resolve.
    DATA lv_code40  TYPE c LENGTH 40.
    DATA lv_ie_key  TYPE c LENGTH 40.
    DATA lv_cnpj40  TYPE c LENGTH 40.
    DATA lv_root40  TYPE c LENGTH 40.
    DATA lv_init    TYPE d.

    lv_code40 = to_upper( condense( CONV string( iv_code ) ) ).
    DATA(lv_cnpj) = to_upper( condense( CONV string( iv_cnpj ) ) ).
    DATA(lv_uf)   = to_upper( condense( CONV string( iv_uf ) ) ).
    DATA(lv_date) = COND d( WHEN iv_date IS INITIAL THEN cl_abap_context_info=>get_system_date( ) ELSE iv_date ).

    DATA(lv_crit) = zcl_txo_status=>is_critical_param( lv_code40 ).
    lv_cnpj40 = lv_cnpj.
    IF strlen( lv_cnpj ) >= 8.
      lv_root40 = substring( val = lv_cnpj off = 0 len = 8 ).
    ENDIF.
    lv_ie_key = |{ lv_cnpj }/{ lv_uf }|.

    SELECT scope_type, scope_key, param_value, status
      FROM ztxo_param
      WHERE param_code = @lv_code40
        AND data_type  = 'B'
        AND status     IN ( 'N', 'V', 'A' )
        AND valid_from <= @lv_date
        AND ( valid_to = @lv_init OR valid_to >= @lv_date )
        AND ( ( scope_type = 'IE'   AND scope_key = @lv_ie_key )
           OR ( scope_type = 'CNPJ' AND scope_key = @lv_cnpj40 )
           OR ( scope_type = 'ROOT' AND scope_key = @lv_root40 )
           OR ( scope_type = 'GLOBAL' ) )
      INTO TABLE @DATA(lt_par).

    DATA(lt_order) = VALUE string_table( ( `IE` ) ( `CNPJ` ) ( `ROOT` ) ( `GLOBAL` ) ).
    LOOP AT lt_order INTO DATA(lv_scope).
      LOOP AT lt_par INTO DATA(ls_par) WHERE scope_type = lv_scope.
        IF lv_crit = abap_true AND ls_par-status <> 'A'.
          CONTINUE.
        ENDIF.
        rs_result-found = abap_true.
        rs_result-scope = lv_scope.
        rs_result-value = xsdbool( to_upper( condense( ls_par-param_value ) ) = 'TRUE' ).
        RETURN.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_boolean.
    rv_value = resolve( iv_code = iv_code
                        iv_cnpj = iv_cnpj
                        iv_uf   = iv_uf
                        iv_date = iv_date )-value.
  ENDMETHOD.

ENDCLASS.


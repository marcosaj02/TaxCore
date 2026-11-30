CLASS zcl_txo_region DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " As 27 UFs do Brasil: usadas SÓ como reserva se o cadastro ZTXO_REGION estiver vazio.
    CONSTANTS gc_ufs_fallback TYPE string
      VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    " ORG-VAL-011: a UF existe e está ativa no cadastro de regiões (país BR).
    " Com o cadastro vazio, vale a lista fixa (não bloqueia por falta de carga inicial).
    CLASS-METHODS is_active_uf
      IMPORTING iv_uf        TYPE clike
      RETURNING VALUE(rv_ok) TYPE abap_boolean.
ENDCLASS.


CLASS zcl_txo_region IMPLEMENTATION.

  METHOD is_active_uf.
    rv_ok = abap_false.
    DATA(lv_uf) = to_upper( condense( CONV string( iv_uf ) ) ).
    IF strlen( lv_uf ) <> 2.
      RETURN.
    ENDIF.

    DATA lv_uf3 TYPE c LENGTH 3.
    lv_uf3 = lv_uf.

    SELECT COUNT( * ) FROM ztxo_region INTO @DATA(lv_total).
    IF lv_total = 0.
      rv_ok = xsdbool( find( val = | { gc_ufs_fallback } | sub = | { lv_uf } | ) >= 0 ).
      RETURN.
    ENDIF.

    SELECT SINGLE @abap_true
      FROM ztxo_region
      WHERE region    = @lv_uf3
        AND country   IN ( 'BR', 'BRA' )
        AND is_active = 'X'
      INTO @rv_ok.
    IF sy-subrc <> 0.
      rv_ok = abap_false.
    ENDIF.
  ENDMETHOD.

ENDCLASS.


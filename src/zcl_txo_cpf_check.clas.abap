CLASS zcl_txo_cpf_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_cpf_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    TYPES: BEGIN OF ty_case,
             cpf      TYPE string,
             expected TYPE abap_boolean,
           END OF ty_case.
    DATA lt_cases TYPE STANDARD TABLE OF ty_case WITH EMPTY KEY.
    lt_cases = VALUE #(
      ( cpf = `52998224725`     expected = abap_true )
      ( cpf = `529.982.247-25`  expected = abap_true )
      ( cpf = `11144477735`     expected = abap_true )
      ( cpf = `12345678909`     expected = abap_true )
      ( cpf = `12345678900`     expected = abap_false )
      ( cpf = `52998224726`     expected = abap_false )
      ( cpf = `11111111111`     expected = abap_false )
      ( cpf = `00000000000`     expected = abap_false )
      ( cpf = `123`             expected = abap_false )
      ( cpf = `5299822472a`     expected = abap_false )
      ( cpf = ``                expected = abap_false ) ).

    DATA(lv_fail) = 0.
    LOOP AT lt_cases INTO DATA(ls_case).
      DATA(lv_got) = zcl_txo_cpf=>is_valid( ls_case-cpf ).
      DATA(lv_ok)  = xsdbool( lv_got = ls_case-expected ).
      IF lv_ok = abap_false.
        lv_fail = lv_fail + 1.
      ENDIF.
      out->write( |[{ COND string( WHEN lv_ok = abap_true THEN `ok` ELSE `FALHOU` ) }] [{ ls_case-cpf }] válido={ lv_got } esperado={ ls_case-expected }| ).
    ENDLOOP.
    out->write( |Máscara de 52998224725: { zcl_txo_cpf=>mask( `52998224725` ) } (esperado ***.982.247-**)| ).
    out->write( |Máscara de lixo: { zcl_txo_cpf=>mask( `123` ) } (esperado ***.***.***-**)| ).
    out->write( |Falhas: { lv_fail }| ).
  ENDMETHOD.

ENDCLASS.


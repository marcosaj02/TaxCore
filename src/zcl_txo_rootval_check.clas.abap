CLASS zcl_txo_rootval_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS try_root
      IMPORTING iv_t TYPE string iv_code TYPE string iv_from TYPE d iv_to TYPE d OPTIONAL
      EXPORTING out TYPE REF TO if_oo_adt_classrun_out.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
ENDCLASS.


CLASS zcl_txo_rootval_check IMPLEMENTATION.

  METHOD try_root.
    MODIFY ENTITIES OF zr_txo_root ENTITY Root
      CREATE FIELDS ( RootCnpj GroupName Description ProfileType ValidFrom ValidTo )
      WITH VALUE #( ( %cid = 'R1' %is_draft = if_abap_behv=>mk-off RootCnpj = iv_code
                      GroupName = `Raiz de teste` Description = `Teste` ProfileType = `PROP` ValidFrom = iv_from ValidTo = iv_to ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_root FAILED DATA(cf) REPORTED DATA(cr).
    DATA(lv_msg) = ``.
    LOOP AT cr-root INTO DATA(ls_c) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_c-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF cf-root IS NOT INITIAL OR f-root IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { lv_msg }| ).
    ELSE.
      mo_out->write( |[{ iv_t }] GRAVADO| ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).
    SELECT COUNT( * ) FROM ztxo_root INTO @DATA(lv_n0).
    out->write( |Raizes antes: { lv_n0 }| ).

    try_root( EXPORTING iv_t = `formato invalido (abc)      ` iv_code = `abc`      iv_from = '20260101' ).
    try_root( EXPORTING iv_t = `7 caracteres                ` iv_code = `1234567`  iv_from = '20260101' ).
    try_root( EXPORTING iv_t = `minusculas e simbolo        ` iv_code = `ab-12345` iv_from = '20260101' ).
    try_root( EXPORTING iv_t = `duplicada (44838979)        ` iv_code = `44838979` iv_from = '20260101' ).
    try_root( EXPORTING iv_t = `vigencia fim antes do inicio` iv_code = `TEST0002` iv_from = '20260601' iv_to = '20260101' ).
    try_root( EXPORTING iv_t = `valida alfanumerica         ` iv_code = `TEST0002` iv_from = '20260101' ).
    try_root( EXPORTING iv_t = `mesma raiz de novo (sobrepoe)` iv_code = `TEST0002` iv_from = '20260201' ).

    " Limpeza: remove so a raiz de teste
    DELETE FROM ztxo_root WHERE root_cnpj = 'TEST0002'.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_root INTO @DATA(lv_n1).
    out->write( |Raizes depois: { lv_n1 } (antes { lv_n0 })| ).
  ENDMETHOD.

ENDCLASS.


CLASS zcl_txo_param_botest DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mt_created TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.

    METHODS try_create
      IMPORTING io_out   TYPE REF TO if_oo_adt_classrun_out
                iv_title TYPE string
                iv_scope TYPE string
                iv_key   TYPE string
                iv_code  TYPE string
                iv_value TYPE string
                iv_dtype TYPE string
                iv_from  TYPE d
                iv_to    TYPE d OPTIONAL.
ENDCLASS.


CLASS zcl_txo_param_botest IMPLEMENTATION.

  METHOD try_create.
    MODIFY ENTITIES OF zr_txo_param
      ENTITY Param
        CREATE FIELDS ( ScopeType ScopeKey ParamCode ParamValue DataType ValidFrom ValidTo )
        WITH VALUE #( ( %cid       = 'P1'
                        ScopeType  = iv_scope
                        ScopeKey   = iv_key
                        ParamCode  = iv_code
                        ParamValue = iv_value
                        DataType   = iv_dtype
                        ValidFrom  = iv_from
                        ValidTo    = iv_to ) )
      MAPPED   DATA(ls_mapped)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    COMMIT ENTITIES RESPONSE OF zr_txo_param
      FAILED   DATA(ls_c_failed)
      REPORTED DATA(ls_c_reported).

    IF ls_failed-param IS INITIAL AND ls_c_failed-param IS INITIAL.
      DATA(lv_uuid) = ls_mapped-param[ 1 ]-ParUuid.
      APPEND lv_uuid TO mt_created.
      SELECT SINGLE scope_type, scope_key, scope_uuid, param_code, status
        FROM ztxo_param
        WHERE par_uuid = @lv_uuid
        INTO @DATA(ls_db).
      io_out->write( |[{ iv_title }] GRAVADO: escopo={ ls_db-scope_type } chave={ ls_db-scope_key } | &&
                     |uuid do escopo { COND string( WHEN ls_db-scope_uuid IS INITIAL THEN `vazio` ELSE `resolvido` ) } | &&
                     |código={ ls_db-param_code } status={ ls_db-status }| ).
    ELSE.
      DATA(lv_msg) = ``.
      LOOP AT ls_c_reported-param INTO DATA(ls_rc) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_rc-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      LOOP AT ls_reported-param INTO DATA(ls_rm) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_rm-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      io_out->write( |[{ iv_title }] RECUSADO: { lv_msg }| ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    SELECT COUNT( * ) FROM ztxo_param INTO @DATA(lv_before).
    out->write( |Parâmetros gravados antes do teste: { lv_before }| ).

    try_create( io_out = out iv_title = `A global válido             ` iv_scope = `GLOBAL` iv_key = `` iv_code = `ALLOW_IE_EXEMPT` iv_value = `FALSE` iv_dtype = `B` iv_from = '20260101' ).
    try_create( io_out = out iv_title = `B CNPJ, chave com máscara   ` iv_scope = `CNPJ` iv_key = `44.838.979/0001-47` iv_code = `allow_ie_exempt` iv_value = `true` iv_dtype = `b` iv_from = '20261101' ).
    try_create( io_out = out iv_title = `C global sobreposto ao A    ` iv_scope = `GLOBAL` iv_key = `` iv_code = `ALLOW_IE_EXEMPT` iv_value = `TRUE` iv_dtype = `B` iv_from = '20260601' ).
    try_create( io_out = out iv_title = `D CNPJ inexistente          ` iv_scope = `CNPJ` iv_key = `11222333000181` iv_code = `ALLOW_IE_EXEMPT` iv_value = `TRUE` iv_dtype = `B` iv_from = '20260101' ).
    try_create( io_out = out iv_title = `E IE em minúsculas          ` iv_scope = `ie` iv_key = `44838979000147/sp` iv_code = `ALLOW_IE_EXEMPT` iv_value = `TRUE` iv_dtype = `B` iv_from = '20261101' ).
    try_create( io_out = out iv_title = `F valor de tipo errado      ` iv_scope = `ROOT` iv_key = `44838979` iv_code = `ALLOW_IE_EXEMPT` iv_value = `12x` iv_dtype = `N` iv_from = '20261101' ).
    try_create( io_out = out iv_title = `G vigência invertida        ` iv_scope = `ROOT` iv_key = `44838979` iv_code = `ALLOW_IE_EXEMPT` iv_value = `TRUE` iv_dtype = `B` iv_from = '20261201' iv_to = '20261101' ).

    " Limpeza: remove só o que este teste criou
    LOOP AT mt_created INTO DATA(lv_uuid).
      DELETE FROM ztxo_param WHERE par_uuid = @lv_uuid.
    ENDLOOP.
    SELECT COUNT( * ) FROM ztxo_param INTO @DATA(lv_after).
    out->write( |Removidos { lines( mt_created ) } registros de teste. Parâmetros após a limpeza: { lv_after } (esperado { lv_before })| ).
  ENDMETHOD.

ENDCLASS.


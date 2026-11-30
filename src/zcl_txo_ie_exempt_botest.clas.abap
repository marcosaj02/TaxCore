CLASS zcl_txo_ie_exempt_botest DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mt_created TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.

    METHODS try_ie
      IMPORTING io_out    TYPE REF TO if_oo_adt_classrun_out
                iv_title  TYPE string
                iv_cnpj   TYPE string
                iv_uf     TYPE string
                iv_reg    TYPE string
                iv_exempt TYPE string
                iv_from   TYPE d
                iv_to     TYPE d.
ENDCLASS.


CLASS zcl_txo_ie_exempt_botest IMPLEMENTATION.

  METHOD try_ie.
    DATA lv_cnpj14 TYPE c LENGTH 14.
    lv_cnpj14 = iv_cnpj.

    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = @lv_cnpj14
      ORDER BY valid_from DESCENDING INTO @DATA(lv_parent) UP TO 1 ROWS.
    ENDSELECT.

    MODIFY ENTITIES OF zr_txo_cnpj
      ENTITY Cnpj
        CREATE BY \_Ie
          FIELDS ( Uf StateReg IsExempt ValidFrom ValidTo )
          WITH VALUE #( ( CnpjUuid  = lv_parent
                          %is_draft = if_abap_behv=>mk-off
                          %target   = VALUE #( ( %cid      = 'I1'
                                                 %is_draft = if_abap_behv=>mk-off
                                                 Uf        = iv_uf
                                                 StateReg  = iv_reg
                                                 IsExempt  = iv_exempt
                                                 ValidFrom = iv_from
                                                 ValidTo   = iv_to ) ) ) )
      MAPPED   DATA(ls_mapped)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj
      FAILED   DATA(ls_c_failed)
      REPORTED DATA(ls_c_reported).

    IF ls_failed-ie IS INITIAL AND ls_c_failed-ie IS INITIAL AND ls_mapped-ie IS NOT INITIAL.
      DATA(lv_uuid) = ls_mapped-ie[ 1 ]-IeUuid.
      APPEND lv_uuid TO mt_created.
      io_out->write( |[{ iv_title }] GRAVADO| ).
    ELSE.
      DATA(lv_msg) = ``.
      LOOP AT ls_c_reported-ie INTO DATA(ls_rc) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_rc-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      LOOP AT ls_reported-ie INTO DATA(ls_rm) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_rm-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      io_out->write( |[{ iv_title }] RECUSADO: { lv_msg }| ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    SELECT COUNT( * ) FROM ztxo_ie INTO @DATA(lv_before).
    out->write( |IEs gravadas antes do teste: { lv_before }| ).

    try_ie( io_out = out iv_title = `A isenta no CNPJ 0147 (parâmetro CNPJ = TRUE)  ` iv_cnpj = `44838979000147` iv_uf = `MG` iv_reg = `` iv_exempt = `X` iv_from = '20261101' iv_to = '20991231' ).
    try_ie( io_out = out iv_title = `B isenta no CNPJ 0228 (só GLOBAL = FALSE)      ` iv_cnpj = `44838979000228` iv_uf = `MG` iv_reg = `` iv_exempt = `X` iv_from = '20261001' iv_to = '20261231' ).
    try_ie( io_out = out iv_title = `C comum no CNPJ 0228 (regra não se aplica)     ` iv_cnpj = `44838979000228` iv_uf = `MG` iv_reg = `12345` iv_exempt = `` iv_from = '20261001' iv_to = '20261231' ).

    " Limpeza: remove só o que este teste criou
    LOOP AT mt_created INTO DATA(lv_uuid).
      DELETE FROM ztxo_ie WHERE ie_uuid = @lv_uuid.
    ENDLOOP.
    SELECT COUNT( * ) FROM ztxo_ie INTO @DATA(lv_after).
    out->write( |Removidos { lines( mt_created ) } registros de teste. IEs após a limpeza: { lv_after } (esperado { lv_before })| ).
  ENDMETHOD.

ENDCLASS.


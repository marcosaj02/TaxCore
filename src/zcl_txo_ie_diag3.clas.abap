CLASS zcl_txo_ie_diag3 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_ie_diag3 IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    SELECT cnpj_uuid, status, valid_from, valid_to FROM ztxo_cnpj WHERE cnpj = '44838979000147'
      ORDER BY valid_from DESCENDING INTO @DATA(ls_c) UP TO 1 ROWS.
    ENDSELECT.
    out->write( |CNPJ 0147: status { ls_c-status } vigencia { ls_c-valid_from } a { ls_c-valid_to }| ).
    SELECT COUNT( * ) FROM ztxo_ie WHERE cnpj_uuid = @ls_c-cnpj_uuid INTO @DATA(lv_ie0).
    out->write( |IEs antes: { lv_ie0 }| ).

    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_Ie FIELDS ( Uf StateReg IsExempt FiscalProfile ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = ls_c-cnpj_uuid %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'I1' %is_draft = if_abap_behv=>mk-off Uf = `ES`
                                           StateReg = `123456780` FiscalProfile = `Contribuinte`
                                           ValidFrom = '20261101' ValidTo = '20991231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).

    out->write( |Apos MODIFY: mapeado { lines( m-ie ) }, falhas { lines( f-ie ) } / { lines( f-cnpj ) }| ).
    LOOP AT r-ie INTO DATA(ls_r) WHERE %msg IS BOUND.
      out->write( |  [modify/ie] { ls_r-%msg->if_message~get_text( ) }| ).
    ENDLOOP.
    LOOP AT r-cnpj INTO DATA(ls_rc) WHERE %msg IS BOUND.
      out->write( |  [modify/cnpj] { ls_rc-%msg->if_message~get_text( ) }| ).
    ENDLOOP.

    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    out->write( |Apos COMMIT: falhas ie { lines( cf-ie ) }, cnpj { lines( cf-cnpj ) }| ).
    LOOP AT cr-ie INTO DATA(ls_cr) WHERE %msg IS BOUND.
      out->write( |  [commit/ie] { ls_cr-%msg->if_message~get_text( ) }| ).
    ENDLOOP.
    LOOP AT cr-cnpj INTO DATA(ls_crc) WHERE %msg IS BOUND.
      out->write( |  [commit/cnpj] { ls_crc-%msg->if_message~get_text( ) }| ).
    ENDLOOP.

    IF cf-ie IS NOT INITIAL OR cf-cnpj IS NOT INITIAL.
      ROLLBACK ENTITIES.
    ELSE.
      SELECT COUNT( * ) FROM ztxo_ie WHERE cnpj_uuid = @ls_c-cnpj_uuid INTO @DATA(lv_ie1).
      out->write( |IEs depois: { lv_ie1 } (a IE de teste fica gravada)| ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.


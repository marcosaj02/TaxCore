CLASS zcl_txo_lockmsg_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.



CLASS ZCL_TXO_LOCKMSG_CHECK IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    SELECT COUNT( * ) FROM ztxo_cnpj_d INTO @DATA(lv_d0).
    IF lv_d0 > 0.
      out->write( |Ja existe rascunho de CNPJ ({ lv_d0 }): descarte-o na tela e rode de novo.| ).
      RETURN.
    ENDIF.

    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147'
      ORDER BY valid_from DESCENDING INTO @DATA(lv_uuid) UP TO 1 ROWS.
    ENDSELECT.
    SELECT COUNT( * ) FROM ztxo_ie WHERE cnpj_uuid = @lv_uuid INTO @DATA(lv_ie0).

    " 1) Abre um rascunho do CNPJ (equivale a clicar em Editar na tela)
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Edit FROM VALUE #( ( %cid = `E1` %key-CnpjUuid = lv_uuid %param-preserve_changes = abap_false ) )
      FAILED DATA(fe) REPORTED DATA(re).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_cnpj_d INTO @DATA(lv_d1).
    out->write( |Rascunhos abertos agora: { lv_d1 } (esperado 1)| ).

    " 2) Tenta gravar uma IE pelo adaptador da carga, como faz o botão Efetivar
    DATA(lo_adapter) = zcl_txo_load_validator=>adapter_for( `IE` ).
    DATA(lt_out) = lo_adapter->create_rows( VALUE #( ( row_no = 2
      payload_json = `{"cnpj":"44838979000147","uf":"PR","state_reg":"111222333","is_exempt":"","fiscal_profile":"","valid_from":"2026-11-01","valid_to":"2099-12-31"}` ) ) ).
    LOOP AT lt_out INTO DATA(ls_o).
      out->write( |Linha { ls_o-row_no }: ok = '{ ls_o-ok }', texto = { ls_o-text }| ).
    ENDLOOP.
    ROLLBACK ENTITIES.

    " 3) Descarta o rascunho
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      EXECUTE Discard FROM VALUE #( ( %key-CnpjUuid = lv_uuid ) )
      FAILED DATA(fd) REPORTED DATA(rd).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_cnpj_d INTO @DATA(lv_d2).
    SELECT COUNT( * ) FROM ztxo_ie WHERE cnpj_uuid = @lv_uuid INTO @DATA(lv_ie1).
    out->write( |Depois: rascunhos { lv_d2 } (esperado 0); IEs { lv_ie1 } (antes { lv_ie0 })| ).
  ENDMETHOD.
ENDCLASS.

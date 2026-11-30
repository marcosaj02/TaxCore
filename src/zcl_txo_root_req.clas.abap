CLASS zcl_txo_root_req DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_root_req IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Pede a ativação da Raiz 44838979 pelo fluxo real (a aprovação é feita por outro passo).
    SELECT SINGLE root_uuid, status FROM ztxo_root WHERE root_cnpj = '44838979' INTO @DATA(ls_r).
    IF ls_r-status <> 'N'.
      out->write( |Raiz ja esta em status { ls_r-status }.| ).
      RETURN.
    ENDIF.
    MODIFY ENTITIES OF zr_txo_root ENTITY Root
      EXECUTE requestApproval FROM VALUE #( ( RootUuid = ls_r-root_uuid %is_draft = if_abap_behv=>mk-off
                                              %param = VALUE za_txo_reason( Reason = `Ativar raiz de teste` ) ) )
      FAILED DATA(f) REPORTED DATA(r).
    DATA(lv_msg) = ``.
    LOOP AT r-root INTO DATA(ls_m) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_m-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-root IS NOT INITIAL.
      ROLLBACK ENTITIES.
      out->write( |Recusado: { lv_msg }| ).
      RETURN.
    ENDIF.
    COMMIT ENTITIES.
    SELECT SINGLE status FROM ztxo_root WHERE root_uuid = @ls_r-root_uuid INTO @DATA(lv_st).
    out->write( |Raiz com status { lv_st } (V = pendente de aprovacao)| ).
  ENDMETHOD.

ENDCLASS.


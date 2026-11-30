CLASS zcl_txo_sim_approve DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_sim_approve IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Aprova TODAS as solicitações pendentes (CNPJ, Raiz e Parâmetro), simulando que vieram de
    " outra pessoa. Só para testes de tela com um único usuário: NÃO usar em produção.
    SELECT appr_uuid, object_type, object_uuid, change_type
      FROM ztxo_approval
      WHERE status = 'P'
      INTO TABLE @DATA(lt_pend).

    IF lt_pend IS INITIAL.
      out->write( |Nenhuma solicitacao pendente.| ).
      RETURN.
    ENDIF.
    out->write( |Pendentes: { lines( lt_pend ) }| ).

    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE status = 'P'.
    COMMIT WORK.

    DATA(ls_reason) = VALUE za_txo_reason( Reason = `aprovacao simulada por execucao` ).

    LOOP AT lt_pend INTO DATA(ls_p).
      DATA(lv_msg) = ``.
      DATA(lv_fail) = abap_false.

      CASE ls_p-object_type.
        WHEN 'CNPJ'.
          MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
            EXECUTE approve FROM VALUE #( ( CnpjUuid = ls_p-object_uuid %is_draft = if_abap_behv=>mk-off %param = ls_reason ) )
            FAILED DATA(fc) REPORTED DATA(rc).
          lv_fail = xsdbool( fc-cnpj IS NOT INITIAL ).
          LOOP AT rc-cnpj INTO DATA(ls_rc) WHERE %msg IS BOUND.
            lv_msg = lv_msg && ls_rc-%msg->if_message~get_text( ) && | |.
          ENDLOOP.
        WHEN 'ROOT'.
          MODIFY ENTITIES OF zr_txo_root ENTITY Root
            EXECUTE approve FROM VALUE #( ( RootUuid = ls_p-object_uuid %is_draft = if_abap_behv=>mk-off %param = ls_reason ) )
            FAILED DATA(fr) REPORTED DATA(rr).
          lv_fail = xsdbool( fr-root IS NOT INITIAL ).
          LOOP AT rr-root INTO DATA(ls_rr) WHERE %msg IS BOUND.
            lv_msg = lv_msg && ls_rr-%msg->if_message~get_text( ) && | |.
          ENDLOOP.
        WHEN 'PARAM'.
          MODIFY ENTITIES OF zr_txo_param ENTITY Param
            EXECUTE approve FROM VALUE #( ( ParUuid = ls_p-object_uuid %is_draft = if_abap_behv=>mk-off %param = ls_reason ) )
            FAILED DATA(fp) REPORTED DATA(rp).
          lv_fail = xsdbool( fp-param IS NOT INITIAL ).
          LOOP AT rp-param INTO DATA(ls_rp) WHERE %msg IS BOUND.
            lv_msg = lv_msg && ls_rp-%msg->if_message~get_text( ) && | |.
          ENDLOOP.
      ENDCASE.

      IF lv_fail = abap_true.
        ROLLBACK ENTITIES.
        out->write( |[{ ls_p-object_type } { ls_p-change_type }] RECUSADO: { lv_msg }| ).
        CONTINUE.
      ENDIF.

      CASE ls_p-object_type.
        WHEN 'CNPJ'.
          COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf1) REPORTED DATA(cr1).
          lv_fail = xsdbool( cf1-cnpj IS NOT INITIAL ).
        WHEN 'ROOT'.
          COMMIT ENTITIES RESPONSE OF zr_txo_root FAILED DATA(cf2) REPORTED DATA(cr2).
          lv_fail = xsdbool( cf2-root IS NOT INITIAL ).
        WHEN 'PARAM'.
          COMMIT ENTITIES RESPONSE OF zr_txo_param FAILED DATA(cf3) REPORTED DATA(cr3).
          lv_fail = xsdbool( cf3-param IS NOT INITIAL ).
      ENDCASE.

      IF lv_fail = abap_true.
        ROLLBACK ENTITIES.
        out->write( |[{ ls_p-object_type } { ls_p-change_type }] FALHOU NO COMMIT| ).
      ELSE.
        out->write( |[{ ls_p-object_type } { ls_p-change_type }] APROVADA| ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


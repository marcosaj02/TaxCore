CLASS zcl_txo_restore_appr DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_restore_appr IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Recria a solicitacao ACTIVATE do CNPJ 0147 (aprovada) apagada por engano pela limpeza de um autoteste.
    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147'
      ORDER BY valid_from DESCENDING INTO @DATA(lv_uuid) UP TO 1 ROWS.
    ENDSELECT.

    SELECT COUNT( * ) FROM ztxo_approval WHERE object_uuid = @lv_uuid AND change_type = 'ACTIVATE' INTO @DATA(lv_cnt).
    IF lv_cnt > 0.
      out->write( |Ja existe solicitacao ACTIVATE para o CNPJ 0147.| ).
      RETURN.
    ENDIF.

    MODIFY ENTITIES OF zr_txo_approval ENTITY Approval
      CREATE FIELDS ( ObjectType ObjectUuid ChangeType Reason RequestedBy RequestedAt Status PayloadJson )
      WITH VALUE #( ( %cid = 'A1' ObjectType = `CNPJ` ObjectUuid = lv_uuid ChangeType = `ACTIVATE`
                      Reason = `Teste` RequestedBy = `OUTRO` RequestedAt = utclong_current( ) Status = `P`
                      PayloadJson = `{"from_status":"N","to_status":"A"}` ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_approval FAILED DATA(cf) REPORTED DATA(cr).
    IF m-approval IS INITIAL OR f-approval IS NOT INITIAL OR cf-approval IS NOT INITIAL.
      ROLLBACK ENTITIES.
      out->write( |Falhou ao recriar.| ).
      RETURN.
    ENDIF.

    MODIFY ENTITIES OF zr_txo_approval ENTITY Approval
      UPDATE FIELDS ( DecidedBy DecidedAt DecisionComment Status )
      WITH VALUE #( ( ApprUuid = m-approval[ 1 ]-ApprUuid DecidedBy = sy-uname DecidedAt = utclong_current( )
                      DecisionComment = `aprovacao simulada por execucao` Status = `A` ) )
      FAILED DATA(f2) REPORTED DATA(r2).
    COMMIT ENTITIES RESPONSE OF zr_txo_approval FAILED DATA(cf2) REPORTED DATA(cr2).
    SELECT change_type, status, requested_by, decided_by FROM ztxo_approval INTO TABLE @DATA(lt_a).
    LOOP AT lt_a INTO DATA(ls_a).
      out->write( |{ ls_a-change_type } situacao { ls_a-status } solicitante { ls_a-requested_by } decidido por { ls_a-decided_by }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


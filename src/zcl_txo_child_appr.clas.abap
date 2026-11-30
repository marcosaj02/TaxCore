CLASS zcl_txo_child_appr DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Aprovação de ATIVAÇÃO (ACTIVATE, N -> A) dos filhos do CNPJ: IE, IM, ENDEREÇO,
    " RESPONSÁVEL, VÍNCULO SAP e VÍNCULO CONTÁBIL. Só trata a tabela de aprovações; quem
    " chama atualiza o status do registro. Texto vazio = tudo certo.
    CLASS-METHODS request
      IMPORTING iv_entity      TYPE clike
                iv_uuid        TYPE sysuuid_x16
                iv_status      TYPE clike
                iv_reason      TYPE string
                iv_change_type TYPE string DEFAULT `ACTIVATE`
      RETURNING VALUE(rv_text) TYPE string.

    CLASS-METHODS decide
      IMPORTING iv_op     TYPE clike
                iv_entity TYPE clike
                iv_uuid   TYPE sysuuid_x16
                iv_status TYPE clike
                iv_reason TYPE string
      EXPORTING ev_text   TYPE string
                ev_target TYPE string.
ENDCLASS.


CLASS zcl_txo_child_appr IMPLEMENTATION.

  METHOD request.
    TYPES: BEGIN OF ty_pl,
             from_status TYPE string,
             to_status   TYPE string,
           END OF ty_pl.

    IF iv_status <> 'N'.
      rv_text = `Só registro Novo vai para aprovação.`.
      RETURN.
    ENDIF.
    IF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_false.
      rv_text = `Sem autorização para esta ação.`.
      RETURN.
    ENDIF.

    MODIFY ENTITIES OF zr_txo_approval
      ENTITY Approval
        CREATE FIELDS ( ObjectType ObjectUuid ChangeType Reason RequestedBy RequestedAt Status PayloadJson )
        WITH VALUE #( ( %cid        = |A{ iv_uuid }|
                        ObjectType  = to_upper( CONV string( iv_entity ) )
                        ObjectUuid  = iv_uuid
                        ChangeType  = iv_change_type
                        Reason      = iv_reason
                        RequestedBy = sy-uname
                        RequestedAt = utclong_current( )
                        Status      = `P`
                        PayloadJson = `{"from_status":"N","to_status":"A"}` ) )
      MAPPED DATA(ls_m) FAILED DATA(ls_f) REPORTED DATA(ls_r).
    IF ls_m-approval IS INITIAL OR ls_f-approval IS NOT INITIAL.
      rv_text = `Falha ao registrar a solicitação.`.
    ENDIF.
  ENDMETHOD.


  METHOD decide.
    TYPES: BEGIN OF ty_pl,
             from_status TYPE string,
             to_status   TYPE string,
           END OF ty_pl.
    DATA ls_pl TYPE ty_pl.

    CLEAR: ev_text, ev_target.
    DATA(lv_reason) = condense( iv_reason ).

    IF iv_status <> 'V'.
      ev_text = `Registro não está pendente de aprovação.`.
      RETURN.
    ENDIF.

    SELECT appr_uuid, requested_by, payload_json
      FROM ztxo_approval
      WHERE object_type = @( to_upper( CONV string( iv_entity ) ) )
        AND object_uuid = @iv_uuid
        AND status      = 'P'
      ORDER BY requested_at DESCENDING
      INTO @DATA(ls_ap) UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc <> 0.
      ev_text = `Sem solicitação pendente.`.
      RETURN.
    ENDIF.

    IF ls_ap-requested_by = sy-uname.
      ev_text = `Quem solicitou não pode decidir (SoD).`.
      RETURN.
    ENDIF.
    IF zcl_txo_auth=>check_org( iv_actvt = '43' ) = abap_false.
      ev_text = `Sem autorização para aprovar.`.
      RETURN.
    ENDIF.
    IF to_upper( CONV string( iv_op ) ) = 'REJECT' AND lv_reason IS INITIAL.
      ev_text = `Informe o comentário da rejeição.`.
      RETURN.
    ENDIF.

    xco_cp_json=>data->from_string( ls_ap-payload_json )->write_to( REF #( ls_pl ) ).
    IF to_upper( CONV string( iv_op ) ) = 'APPROVE'.
      ev_target = COND #( WHEN ls_pl-to_status IS NOT INITIAL THEN ls_pl-to_status ELSE `A` ).
    ELSE.
      ev_target = COND #( WHEN ls_pl-from_status IS NOT INITIAL THEN ls_pl-from_status ELSE `N` ).
    ENDIF.

    MODIFY ENTITIES OF zr_txo_approval
      ENTITY Approval
        UPDATE FIELDS ( DecidedBy DecidedAt DecisionComment Status )
        WITH VALUE #( ( ApprUuid        = ls_ap-appr_uuid
                        DecidedBy       = sy-uname
                        DecidedAt       = utclong_current( )
                        DecisionComment = lv_reason
                        Status          = COND #( WHEN to_upper( CONV string( iv_op ) ) = 'APPROVE' THEN 'A' ELSE 'R' ) ) )
      FAILED DATA(ls_f) REPORTED DATA(ls_r).
    IF ls_f-approval IS NOT INITIAL.
      ev_text = `Falha ao registrar a decisão.`.
      CLEAR ev_target.
    ENDIF.
  ENDMETHOD.

ENDCLASS.


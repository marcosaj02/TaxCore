CLASS lsc_zr_txo_root DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_root IMPLEMENTATION.

  METHOD save_modified.
    zcl_txo_audit=>log_rows( iv_type = 'ROOT' iv_key_field = 'ROOTUUID' iv_action = 'CREATE' it_rows = create-root ).
    zcl_txo_audit=>log_rows( iv_type = 'ROOT' iv_key_field = 'ROOTUUID' iv_action = 'UPDATE' it_rows = update-root ).
    zcl_txo_audit=>log_rows( iv_type = 'ROOT' iv_key_field = 'ROOTUUID' iv_action = 'DELETE' it_rows = delete-root ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Root DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Root RESULT result.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Root~SetInitialStatus.

    METHODS ValidateRoot FOR VALIDATE ON SAVE
      IMPORTING keys FOR Root~ValidateRoot.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Root~UploadFile.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Root~Atualizar.

    TYPES: BEGIN OF ty_req,
             root_uuid TYPE sysuuid_x16,
             reason    TYPE c LENGTH 500,
           END OF ty_req,
           ty_reqs TYPE STANDARD TABLE OF ty_req WITH EMPTY KEY,
           BEGIN OF ty_res,
             root_uuid TYPE sysuuid_x16,
             text      TYPE string,
           END OF ty_res,
           ty_ress TYPE STANDARD TABLE OF ty_res WITH EMPTY KEY,
           BEGIN OF ty_pl,
             from_status TYPE string,
             to_status   TYPE string,
           END OF ty_pl.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Root RESULT result.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION Root~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Root~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Root~reject RESULT result.
    METHODS approveL1 FOR MODIFY
      IMPORTING keys FOR ACTION Root~approveL1 RESULT result.
    METHODS inactivate FOR MODIFY
      IMPORTING keys FOR ACTION Root~inactivate RESULT result.
    METHODS reactivate FOR MODIFY
      IMPORTING keys FOR ACTION Root~reactivate RESULT result.

    METHODS run
      IMPORTING iv_op         TYPE string
                it_reqs       TYPE ty_reqs
      RETURNING VALUE(rt_res) TYPE ty_ress.
    METHODS create_approval
      IMPORTING iv_uuid      TYPE sysuuid_x16
                iv_type      TYPE string
                iv_reason    TYPE string
                iv_from      TYPE string
                iv_to        TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_boolean.
    METHODS set_status
      IMPORTING iv_uuid   TYPE sysuuid_x16
                iv_status TYPE clike.
ENDCLASS.


CLASS lhc_Root IMPLEMENTATION.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera tudo. Substituir por AUTHORITY-CHECK no objeto
    " ZTXO_ORG (ACTVT) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%delete = if_abap_behv=>mk-on.
      result-%delete = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_delete ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      result-%update = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-Edit = if_abap_behv=>mk-on.
      result-%action-Edit = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                                    THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD UploadFile.
    " Botão "Carregar arquivo" da lista de Raízes: cria o job de carga (ROOT).
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'ROOT'
                  iv_file_name   = CONV string( ls_key-%param-_File-FileName )
                  iv_mime_type   = CONV string( ls_key-%param-_File-MimeType )
                  iv_content     = ls_key-%param-_File-FileContent
        IMPORTING ev_ok          = DATA(lv_ok)
                  ev_text        = DATA(lv_text) ).

      IF lv_ok = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-success
                                 text     = lv_text ) )
          TO reported-root.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-root.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text ) )
          TO reported-root.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'ROOT' iv_uuid = r-RootUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approveL1       = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-inactivate      = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'A'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reactivate      = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'I'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD set_status.
    MODIFY ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root UPDATE FIELDS ( Status )
      WITH VALUE #( ( RootUuid = iv_uuid %is_draft = if_abap_behv=>mk-off Status = iv_status ) ).
  ENDMETHOD.


  METHOD create_approval.
    MODIFY ENTITIES OF zr_txo_approval
      ENTITY Approval
        CREATE FIELDS ( ObjectType ObjectUuid ChangeType Reason RequestedBy RequestedAt Status PayloadJson )
        WITH VALUE #( ( %cid        = |A{ iv_uuid }|
                        ObjectType  = `ROOT`
                        ObjectUuid  = iv_uuid
                        ChangeType  = iv_type
                        Reason      = iv_reason
                        RequestedBy = sy-uname
                        RequestedAt = utclong_current( )
                        Status      = `P`
                        PayloadJson = |\{"from_status":"{ iv_from }","to_status":"{ iv_to }"\}| ) )
      MAPPED DATA(ls_m) FAILED DATA(ls_f) REPORTED DATA(ls_r).
    rv_ok = xsdbool( ls_m-approval IS NOT INITIAL AND ls_f-approval IS INITIAL ).
  ENDMETHOD.


  METHOD run.
    DATA lv_text   TYPE string.
    DATA lv_reason TYPE string.
    DATA lv_ok     TYPE abap_boolean.
    DATA lv_cnt    TYPE i.
    DATA lv_target TYPE string.
    DATA lv_init   TYPE d.
    DATA ls_pl     TYPE ty_pl.

    LOOP AT it_reqs INTO DATA(ls_req).
      CLEAR: lv_text, lv_reason, ls_pl, lv_target.
      lv_reason = condense( CONV string( ls_req-reason ) ).

      READ ENTITIES OF zr_txo_root IN LOCAL MODE
        ENTITY Root FIELDS ( RootCnpj Status ValidFrom ValidTo )
        WITH VALUE #( ( RootUuid = ls_req-root_uuid %is_draft = if_abap_behv=>mk-off ) )
        RESULT DATA(lt_r).

      IF lt_r IS INITIAL.
        lv_text = `Raiz não encontrada ou em rascunho.`.
      ELSE.
        DATA(ls_r)    = lt_r[ 1 ].
        DATA(lv_root) = CONV string( ls_r-RootCnpj ).

        CASE iv_op.

          WHEN 'REQUEST'.
            IF ls_r-Status <> 'N'.
              lv_text = `Só Raiz Nova pode ir para aprovação.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              lv_ok = create_approval( iv_uuid = ls_r-RootUuid iv_type = `ACTIVATE` iv_reason = lv_reason
                                       iv_from = `N` iv_to = `A` ).
              IF lv_ok = abap_true.
                set_status( iv_uuid = ls_r-RootUuid iv_status = 'V' ).
              ELSE.
                lv_text = `Falha ao registrar a solicitação.`.
              ENDIF.
            ENDIF.

          WHEN 'INACTIVATE'.
            SELECT COUNT( * ) FROM ztxo_cnpj
              WHERE root_uuid = @ls_r-RootUuid
                AND ( status = 'N' OR status = 'V' OR status = 'A' )
              INTO @lv_cnt.
            IF ls_r-Status <> 'A'.
              lv_text = `Só Raiz Ativa pode ser inativada.`.
            ELSEIF lv_reason IS INITIAL.
              lv_text = `Informe o motivo.`.
            ELSEIF lv_cnt > 0.
              lv_text = `Raiz com CNPJ em uso.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_delete iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              lv_ok = create_approval( iv_uuid = ls_r-RootUuid iv_type = `INACTIVATE` iv_reason = lv_reason
                                       iv_from = `A` iv_to = `I` ).
              IF lv_ok = abap_true.
                set_status( iv_uuid = ls_r-RootUuid iv_status = 'V' ).
              ELSE.
                lv_text = `Falha ao registrar a solicitação.`.
              ENDIF.
            ENDIF.

          WHEN 'REACTIVATE'.
            IF ls_r-Status <> 'I'.
              lv_text = `Só Raiz Inativa pode ser reativada.`.
            ELSEIF lv_reason IS INITIAL.
              lv_text = `Informe o motivo.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              DATA(lv_to_eff) = zcl_txo_validity=>end_of( ls_r-ValidTo ).
              SELECT COUNT( * )
                FROM ztxo_root
                WHERE root_cnpj  =  @ls_r-RootCnpj
                  AND root_uuid  <> @ls_r-RootUuid
                  AND ( status = 'N' OR status = 'V' OR status = 'A' )
                  AND valid_from <= @lv_to_eff
                  AND ( valid_to = @lv_init OR valid_to >= @ls_r-ValidFrom )
                INTO @lv_cnt.
              IF lv_cnt > 0.
                lv_text = `Já existe Raiz ativa na vigência.`.
              ELSE.
                set_status( iv_uuid = ls_r-RootUuid iv_status = 'A' ).
              ENDIF.
            ENDIF.

          WHEN 'APPROVEL1'.
            IF ls_r-Status <> 'V'.
              lv_text = `Raiz não está pendente de aprovação.`.
            ELSE.
              lv_text = zcl_txo_appr_lvl=>record_level1( iv_object_type = 'ROOT'
                                                         iv_object_uuid = ls_r-RootUuid
                                                         iv_root = lv_root ).
            ENDIF.

          WHEN 'APPROVE' OR 'REJECT'.
            IF ls_r-Status <> 'V'.
              lv_text = `Raiz não está pendente de aprovação.`.
            ELSE.
              SELECT appr_uuid, requested_by, change_type, payload_json
                FROM ztxo_approval
                WHERE object_type = 'ROOT'
                  AND object_uuid = @ls_r-RootUuid
                  AND status      = 'P'
                ORDER BY requested_at DESCENDING
                INTO @DATA(ls_ap) UP TO 1 ROWS.
              ENDSELECT.
              IF sy-subrc <> 0.
                lv_text = `Sem solicitação pendente.`.
              ELSEIF ls_ap-requested_by = sy-uname.
                lv_text = `Quem solicitou não pode decidir (SoD).`.
              ELSEIF zcl_txo_auth=>check_org( iv_actvt = '43' iv_root = lv_root ) = abap_false.
                lv_text = `Sem autorização para aprovar.`.
              ELSEIF iv_op = 'APPROVE' AND ls_ap-change_type = 'ACTIVATE'
                 AND zcl_txo_appr_lvl=>level2_problem( iv_payload = ls_ap-payload_json iv_requested_by = ls_ap-requested_by iv_root = lv_root ) IS NOT INITIAL.
                lv_text = zcl_txo_appr_lvl=>level2_problem( iv_payload = ls_ap-payload_json iv_requested_by = ls_ap-requested_by iv_root = lv_root ).
              ELSEIF iv_op = 'REJECT' AND lv_reason IS INITIAL.
                lv_text = `Informe o comentário da rejeição.`.
              ELSE.
                xco_cp_json=>data->from_string( ls_ap-payload_json )->write_to( REF #( ls_pl ) ).
                IF iv_op = 'APPROVE'.
                  lv_target = COND #( WHEN ls_pl-to_status IS NOT INITIAL THEN ls_pl-to_status ELSE `A` ).
                ELSE.
                  lv_target = COND #( WHEN ls_pl-from_status IS NOT INITIAL THEN ls_pl-from_status ELSE `N` ).
                ENDIF.
                set_status( iv_uuid = ls_r-RootUuid iv_status = lv_target ).
                MODIFY ENTITIES OF zr_txo_approval
                  ENTITY Approval
                    UPDATE FIELDS ( DecidedBy DecidedAt DecisionComment Status )
                    WITH VALUE #( ( ApprUuid        = ls_ap-appr_uuid
                                    DecidedBy       = sy-uname
                                    DecidedAt       = utclong_current( )
                                    DecisionComment = lv_reason
                                    Status          = COND #( WHEN iv_op = 'APPROVE' THEN 'A' ELSE 'R' ) ) )
                  FAILED DATA(ls_f) REPORTED DATA(ls_rp).
                IF ls_f-approval IS NOT INITIAL.
                  lv_text = `Falha ao registrar a decisão.`.
                ENDIF.
              ENDIF.
            ENDIF.

        ENDCASE.
      ENDIF.

      APPEND VALUE #( root_uuid = ls_req-root_uuid text = lv_text ) TO rt_res.
    ENDLOOP.
  ENDMETHOD.


  METHOD requestApproval.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( root_uuid = <k>-RootUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `REQUEST` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY RootUuid = ls_res-root_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-root.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-root.
    ENDLOOP.
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD approve.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( root_uuid = <k>-RootUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `APPROVE` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY RootUuid = ls_res-root_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-root.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-root.
    ENDLOOP.
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD approveL1.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( root_uuid = <k>-RootUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `APPROVEL1` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY RootUuid = ls_res-root_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-root.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-root.
    ENDLOOP.
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD reject.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( root_uuid = <k>-RootUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `REJECT` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY RootUuid = ls_res-root_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-root.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-root.
    ENDLOOP.
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD inactivate.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( root_uuid = <k>-RootUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `INACTIVATE` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY RootUuid = ls_res-root_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-root.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-root.
    ENDLOOP.
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD reactivate.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( root_uuid = <k>-RootUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `REACTIVATE` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY RootUuid = ls_res-root_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-root.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-root.
    ENDLOOP.
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD ValidateRoot.
    " ORG-VAL-001: 8 caracteres [0-9A-Z]. ORG-VAL-002: sem duplicidade nem vigência sobreposta.
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root FIELDS ( RootCnpj Description ProfileType ValidFrom ValidTo )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_root).

    LOOP AT lt_root INTO DATA(ls_root).
      APPEND VALUE #( %tky = ls_root-%tky %state_area = 'VAL_ROOT' ) TO reported-root.

      DATA(lv_code) = condense( CONV string( ls_root-RootCnpj ) ).
      DATA(lv_text) = ``.

      IF NOT matches( val = lv_code pcre = `[0-9A-Z]{8}` ).
        lv_text = `Raiz: use 8 letras maiúsculas ou números.`.
      ELSEIF ls_root-ValidFrom IS INITIAL.
        lv_text = `Informe o início da vigência.`.
      ELSEIF ls_root-Description IS INITIAL.
        lv_text = `Informe a descrição da raiz.`.
      ELSEIF ls_root-ProfileType IS INITIAL.
        lv_text = `Informe o tipo de perfil.`.
      ELSEIF zcl_txo_ibge=>code_in_list( iv_list = 'PROFILE_TYPE' iv_code = ls_root-ProfileType ) = abap_false.
        lv_text = `Perfil inválido: use um da lista.`.
      ELSEIF ls_root-ValidTo IS NOT INITIAL AND ls_root-ValidTo < ls_root-ValidFrom.
        lv_text = `Vigência: início maior que o fim.`.
      ELSE.
        DATA lv_none TYPE d.
        DATA(lv_hi) = COND d( WHEN ls_root-ValidTo IS INITIAL THEN '99991231' ELSE ls_root-ValidTo ).
        DATA lv_code8 TYPE c LENGTH 8.
        lv_code8 = lv_code.
        SELECT COUNT( * ) FROM ztxo_root
          WHERE root_cnpj  = @lv_code8
            AND root_uuid <> @ls_root-RootUuid
            AND ( status = 'N' OR status = 'V' OR status = 'A' )
            AND valid_from <= @lv_hi
            AND ( valid_to = @lv_none OR valid_to >= @ls_root-ValidFrom )
          INTO @DATA(lv_dup).
        IF lv_dup > 0.
          lv_text = `Raiz já cadastrada na vigência.`.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_root-%tky ) TO failed-root.
        APPEND VALUE #( %tky        = ls_root-%tky
                        %state_area = 'VAL_ROOT'
                        %msg        = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                             text     = lv_text )
                        %element-RootCnpj = if_abap_behv=>mk-on ) TO reported-root.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD SetInitialStatus.
    " Todo registro nasce com status N (Novo/Proposto).
    READ ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_root).

    DELETE lt_root WHERE Status IS NOT INITIAL.
    CHECK lt_root IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_root IN LOCAL MODE
      ENTITY Root
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_root IN lt_root LET lv_st = zcl_txo_status=>initial( 'ROOT' ) IN
                      ( %tky   = ls_root-%tky
                        Status = lv_st ) ).
  ENDMETHOD.

ENDCLASS.


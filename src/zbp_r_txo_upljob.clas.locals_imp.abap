CLASS lsc_zr_txo_upljob DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_upljob IMPLEMENTATION.

  METHOD save_modified.
    DATA ls_issue TYPE ztxo_valissue.
    GET TIME STAMP FIELD DATA(lv_ts).
    DATA(lv_now) = utclong_current( ).

    " ORG-VAL-047: cada linha com erro da carga vira uma pendência de validação.
    LOOP AT create-item ASSIGNING FIELD-SYMBOL(<ci>) WHERE Status = 'ER' OR Status = 'DF'.
      SELECT SINGLE entity_type FROM ztxo_upljob WHERE job_uuid = @<ci>-JobUuid INTO @DATA(lv_entity).
      CLEAR ls_issue.
      TRY.
          ls_issue-issue_uuid = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error.
          CONTINUE.
      ENDTRY.
      ls_issue-client                = sy-mandt.
      ls_issue-source_type           = 'UPLOAD'.
      ls_issue-source_uuid           = <ci>-JobUuid.
      ls_issue-entity_type           = lv_entity.
      ls_issue-entity_uuid           = <ci>-ItemUuid.
      ls_issue-rule_code             = 'ORG-VAL-047'.
      ls_issue-severity              = 'E'.
      ls_issue-message_text          = |Linha { <ci>-RowNo }: { <ci>-ErrorText }|.
      ls_issue-status                = 'O'.
      ls_issue-owner                 = sy-uname.
      ls_issue-created_by            = sy-uname.
      ls_issue-created_at            = lv_ts.
      ls_issue-last_changed_by       = sy-uname.
      ls_issue-last_changed_at       = lv_ts.
      ls_issue-local_last_changed_at = lv_ts.
      INSERT ztxo_valissue FROM @ls_issue.
    ENDLOOP.

    " Linhas apagadas (nova validação do mesmo arquivo): as pendências ficam resolvidas.
    LOOP AT delete-item ASSIGNING FIELD-SYMBOL(<di>).
      UPDATE ztxo_valissue SET status = 'R', resolved_at = @lv_now
        WHERE entity_uuid = @<di>-ItemUuid AND status = 'O'.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Job DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Job RESULT result.

    METHODS SetDefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Job~SetDefaults.

    METHODS ValidateFile FOR VALIDATE ON SAVE
      IMPORTING keys FOR Job~ValidateFile.

    METHODS Validate FOR MODIFY
      IMPORTING keys FOR ACTION Job~Validate RESULT result.

    METHODS CommitLoad FOR MODIFY
      IMPORTING keys FOR ACTION Job~CommitLoad RESULT result.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Job~Atualizar.

    METHODS ApproveLoad FOR MODIFY
      IMPORTING keys FOR ACTION Job~ApproveLoad RESULT result.

    METHODS RejectLoad FOR MODIFY
      IMPORTING keys FOR ACTION Job~RejectLoad RESULT result.

    METHODS CancelLoad FOR MODIFY
      IMPORTING keys FOR ACTION Job~CancelLoad RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Job RESULT result.
ENDCLASS.


CLASS lhc_Job IMPLEMENTATION.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera tudo. Substituir por AUTHORITY-CHECK no objeto
    " ZTXO_ORG (ACTVT) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%action-CommitLoad = if_abap_behv=>mk-on.
      result-%action-CommitLoad = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-Validate = if_abap_behv=>mk-on.
      result-%action-Validate = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                        THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD get_instance_features.
    " Validar: enquanto a carga não foi efetivada. Efetivar: só com status VK.
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_job).

    result = VALUE #( FOR ls_job IN lt_job
      ( %tky               = ls_job-%tky
        %action-Validate   = COND #( WHEN ls_job-Status = 'RJ' OR ls_job-Status = 'CN' OR ls_job-Status = 'CM' OR ls_job-Status = 'OK'
                                       OR ls_job-Status = 'PC' OR ls_job-Status = 'CE'
                                     THEN if_abap_behv=>fc-o-disabled
                                     ELSE if_abap_behv=>fc-o-enabled )
        %action-ApproveLoad = COND #( WHEN ls_job-Status = 'PA' THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-RejectLoad  = COND #( WHEN ls_job-Status = 'PA' THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-CancelLoad  = COND #( WHEN ls_job-Status = 'CM' OR ls_job-Status = 'OK' OR ls_job-Status = 'PC'
                                        OR ls_job-Status = 'CE' OR ls_job-Status = 'RJ' OR ls_job-Status = 'CN'
                                      THEN if_abap_behv=>fc-o-disabled ELSE if_abap_behv=>fc-o-enabled )
        %action-CommitLoad = COND #( WHEN ls_job-Status = 'VK' OR ls_job-Status = 'AP'
                                     THEN if_abap_behv=>fc-o-enabled
                                     ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD ApproveLoad.
    " ET 11.2 LOAD_CRITICAL: carga de Raiz/CNPJ (status PA) precisa da aprovação de outra pessoa.
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = ``.
      DATA(lv_target) = ``.
      IF <c>-Status <> 'PA'.
        lv_text = `Carga não está aguardando aprovação.`.
      ELSE.
        zcl_txo_child_appr=>decide( EXPORTING iv_op = 'APPROVE' iv_entity = 'LOAD' iv_uuid = <c>-JobUuid
                                              iv_status = 'V' iv_reason = CONV #( <k>-%param-Reason )
                                    IMPORTING ev_text = lv_text ev_target = lv_target ).
      ENDIF.
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
          ENTITY Job UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'AP' ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-job.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-job.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD RejectLoad.
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = ``.
      DATA(lv_target) = ``.
      IF <c>-Status <> 'PA'.
        lv_text = `Carga não está aguardando aprovação.`.
      ELSE.
        zcl_txo_child_appr=>decide( EXPORTING iv_op = 'REJECT' iv_entity = 'LOAD' iv_uuid = <c>-JobUuid
                                              iv_status = 'V' iv_reason = CONV #( <k>-%param-Reason )
                                    IMPORTING ev_text = lv_text ev_target = lv_target ).
      ENDIF.
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
          ENTITY Job UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'RJ' ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-job.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-job.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD CancelLoad.
    " Cancela a carga antes da efetivação (UP, VE, VK, PA ou AP). Registro final não muda.
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF <c>-Status = 'CM' OR <c>-Status = 'OK' OR <c>-Status = 'PC' OR <c>-Status = 'CE'
         OR <c>-Status = 'RJ' OR <c>-Status = 'CN'.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-job.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = `Esta carga não pode mais ser cancelada.` ) ) TO reported-job.
      ELSE.
        MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
          ENTITY Job UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'CN' ) ).
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD CommitLoad.
    " Efetiva a carga validada (status VK): grava as linhas por EML nos MESMOS BOs
    " da tela (ZR_TXO_ROOT / ZR_TXO_CNPJ), na transação desta ação. Se qualquer
    " linha falhar, a ação inteira falha e nada é gravado (decisão do projeto).
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job
        FIELDS ( EntityType Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_job)
      ENTITY Job BY \_Item
        FIELDS ( JobUuid RowNo Status PayloadJson )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    DATA lt_in      TYPE zif_txo_load_entity=>ty_commit_ins.
    DATA lt_upd     TYPE TABLE FOR UPDATE zr_txo_upljob\\Item.
    DATA lv_bad_row TYPE i.
    DATA lv_bad_why TYPE string.
    DATA lv_text    TYPE string.

    LOOP AT lt_job INTO DATA(ls_job).
      CLEAR lv_text.

      IF ls_job-Status <> 'VK' AND ls_job-Status <> 'AP'.
        lv_text = |Só efetiva carga validada (VK) ou aprovada (AP).|.
      ELSE.
        DATA(lo_adapter) = zcl_txo_load_validator=>adapter_for( CONV string( ls_job-EntityType ) ).
        IF lo_adapter IS NOT BOUND.
          lv_text = |Entidade sem adaptador de carga.|.
        ENDIF.
      ENDIF.

      IF lv_text IS INITIAL.
        CLEAR lt_in.
        LOOP AT lt_items INTO DATA(ls_item)
             WHERE JobUuid = ls_job-JobUuid AND ( Status = 'VA' OR Status = 'WN' ).
          APPEND VALUE #( row_no       = ls_item-RowNo
                          payload_json = ls_item-PayloadJson ) TO lt_in.
        ENDLOOP.
        IF lt_in IS INITIAL.
          lv_text = |Nenhuma linha válida para efetivar.|.
        ENDIF.
      ENDIF.

      IF lv_text IS INITIAL.
        " A trilha de auditoria é gravada no commit do RAP, depois desta ação: marca a origem como carga.
        zcl_txo_audit=>gv_source = 'LOAD'.
        DATA(lt_out) = lo_adapter->create_rows( lt_in ).

        CLEAR lv_bad_row.
        LOOP AT lt_out INTO DATA(ls_out) WHERE ok = abap_false.
          lv_bad_row = ls_out-row_no.
          lv_bad_why = ls_out-text.
          EXIT.
        ENDLOOP.
        IF lv_bad_row > 0.
          lv_text = |Efetivação abortada: falha na linha { lv_bad_row }: { lv_bad_why }|.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_job-%tky ) TO failed-job.
        APPEND VALUE #( %tky = ls_job-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text ) )
          TO reported-job.
        CONTINUE.
      ENDIF.

      " Marca cada linha como efetivada e guarda o registro criado
      CLEAR lt_upd.
      LOOP AT lt_out INTO ls_out.
        READ TABLE lt_items INTO ls_item WITH KEY JobUuid = ls_job-JobUuid RowNo = ls_out-row_no.
        IF sy-subrc = 0.
          APPEND VALUE #( %tky       = ls_item-%tky
                          Status     = 'CM'
                          PayloadJson = zcl_txo_load_util=>mask_personal( ls_item-PayloadJson )
                          TargetUuid = ls_out-target_uuid
                          %control   = VALUE #( PayloadJson = if_abap_behv=>mk-on Status     = if_abap_behv=>mk-on
                                                TargetUuid = if_abap_behv=>mk-on ) )
            TO lt_upd.
        ENDIF.
      ENDLOOP.
      MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
        ENTITY Item
          UPDATE FROM lt_upd.

      MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
        ENTITY Job
          UPDATE FIELDS ( Status FinishedAt )
          WITH VALUE #( ( %tky       = ls_job-%tky
                          Status     = 'OK'
                          FinishedAt = utclong_current( ) ) ).

      APPEND VALUE #( %tky = ls_job-%tky
                      %msg = new_message_with_text(
                               severity = if_abap_behv_message=>severity-success
                               text     = |Efetivadas { lines( lt_out ) } linhas com sucesso.| ) )
        TO reported-job.
    ENDLOOP.

    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_r IN lt_result ( %tky = ls_r-%tky %param = ls_r ) ).
  ENDMETHOD.


  METHOD Validate.
    " Lê o arquivo do job, valida cada linha com o adaptador da entidade e grava
    " a prévia em ZTXO_UPLITEM. Não grava nada nas tabelas de destino (etapa 3).
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job
        FIELDS ( EntityType FileType FileContent Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_job).

    DATA lt_items  TYPE zcl_txo_load_validator=>ty_items.
    DATA lv_total  TYPE i.
    DATA lv_valid  TYPE i.
    DATA lv_errors TYPE i.
    DATA lv_error  TYPE string.
    DATA lv_status TYPE c LENGTH 2.
    DATA lv_text   TYPE string.
    DATA lv_sev    TYPE if_abap_behv_message=>t_severity.
    DATA lv_short  TYPE string.
    DATA lv_err    TYPE string.
    DATA lv_line   TYPE string.
    DATA lv_shown  TYPE i.
    DATA lv_vonly  TYPE abap_boolean.
    DATA lv_job_text TYPE string.

    LOOP AT lt_job INTO DATA(ls_job).
      " Carga já efetivada não pode ser revalidada
      IF ls_job-Status = 'CM' OR ls_job-Status = 'OK' OR ls_job-Status = 'PC' OR ls_job-Status = 'CE' OR ls_job-Status = 'RJ' OR ls_job-Status = 'CN'.
        APPEND VALUE #( %tky = ls_job-%tky ) TO failed-job.
        APPEND VALUE #( %tky = ls_job-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = |Carga já efetivada: não pode ser revalidada.| ) )
          TO reported-job.
        CONTINUE.
      ENDIF.

      " Remove a prévia anterior (revalidação)
      READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
        ENTITY Job BY \_Item
          FIELDS ( ItemUuid )
          WITH VALUE #( ( %tky = ls_job-%tky ) )
        RESULT DATA(lt_old).
      IF lt_old IS NOT INITIAL.
        MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
          ENTITY Item
            DELETE FROM VALUE #( FOR ls_old IN lt_old ( %tky = ls_old-%tky ) ).
      ENDIF.

      DATA(lv_started) = utclong_current( ).

      CLEAR: lt_items, lv_total, lv_valid, lv_errors, lv_error, lv_short, lv_vonly.
      zcl_txo_load_validator=>run(
        EXPORTING iv_entity_type = CONV string( ls_job-EntityType )
                  iv_file_type   = CONV string( ls_job-FileType )
                  iv_content     = ls_job-FileContent
        IMPORTING et_items       = lt_items
                  ev_total       = lv_total
                  ev_valid       = lv_valid
                  ev_errors      = lv_errors
                  ev_error       = lv_error
                  ev_error_short = lv_short
                  ev_validate_only = lv_vonly ).

      " VE = arquivo rejeitado ou com linhas com erro; VK = tudo válido
      lv_job_text = lv_error.
      IF lv_vonly = abap_true AND lv_error IS INITIAL.
        lv_job_text = |Sem a coluna valid_from: vigência não conferida (só teste). Adicione valid_from ao arquivo para poder efetivar.|.
      ENDIF.

      IF lv_error IS NOT INITIAL OR lv_errors > 0 OR lv_vonly = abap_true.
        lv_status = 'VE'.
      ELSE.
        lv_status = COND #( WHEN ls_job-EntityType = 'ROOT' OR ls_job-EntityType = 'CNPJ' THEN 'PA' ELSE 'VK' ).
        IF lv_status = 'PA'.
          " LOAD_CRITICAL: carga de Raiz/CNPJ aguarda aprovação de outra pessoa.
          SELECT COUNT( * ) FROM ztxo_approval
            WHERE object_type = 'LOAD' AND object_uuid = @ls_job-JobUuid AND status = 'P'
            INTO @DATA(lv_pend).
          IF lv_pend = 0.
            zcl_txo_child_appr=>request( iv_entity = 'LOAD' iv_uuid = ls_job-JobUuid iv_status = 'N'
                                         iv_reason = |Carga { ls_job-EntityType }| iv_change_type = `LOAD_CRITICAL` ).
          ENDIF.
        ENDIF.
      ENDIF.

      MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
        ENTITY Job
          UPDATE FIELDS ( Status TotalRows ValidRows ErrorRows StartedAt FinishedAt ErrorText )
          WITH VALUE #( ( %tky       = ls_job-%tky
                          Status     = lv_status
                          TotalRows  = lv_total
                          ValidRows  = lv_valid
                          ErrorRows  = lv_errors
                          StartedAt  = lv_started
                          FinishedAt = utclong_current( )
                          ErrorText  = lv_job_text ) ).

      " Primeiras linhas com erro, com o motivo, direto na tela (até 50 caracteres cada)
      lv_shown = 0.
      LOOP AT lt_items INTO DATA(ls_bad) WHERE status = 'ER' OR status = 'DF'.
        lv_shown = lv_shown + 1.
        IF lv_shown > 5.
          EXIT.
        ENDIF.
        lv_err = condense( ls_bad-error_text ).
        IF contains( val = lv_err sub = ` | ` ).
          lv_err = substring_before( val = lv_err sub = ` | ` ).
        ENDIF.
        lv_line = |Linha { ls_bad-row_no }: { lv_err }|.
        IF strlen( lv_line ) > 50.
          lv_line = substring( val = lv_line off = 0 len = 47 ) && `...`.
        ENDIF.
        APPEND VALUE #( %tky = ls_job-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_line ) )
          TO reported-job.
      ENDLOOP.
      IF lv_errors > 5.
        APPEND VALUE #( %tky = ls_job-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = |E mais { lv_errors - 5 } linhas com erro.| ) )
          TO reported-job.
      ENDIF.

      IF lt_items IS NOT INITIAL.
        MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
          ENTITY Job
            CREATE BY \_Item
              FIELDS ( RowNo Action Status PayloadJson ErrorText )
              WITH VALUE #( ( %tky    = ls_job-%tky
                              %target = VALUE #( FOR ls_i IN lt_items INDEX INTO lv_idx
                                                 ( %cid        = |ITEM{ lv_idx }|
                                                   RowNo       = ls_i-row_no
                                                   Action      = ls_i-action
                                                   Status      = ls_i-status
                                                   PayloadJson = ls_i-payload_json
                                                   ErrorText   = ls_i-error_text ) ) ) ).
      ENDIF.

      IF lv_error IS NOT INITIAL.
        lv_sev  = if_abap_behv_message=>severity-error.
        lv_text = lv_short.
      ELSEIF lv_vonly = abap_true.
        lv_sev  = if_abap_behv_message=>severity-warning.
        lv_text = |Sem valid_from: vigência não conferida.|.
      ELSEIF lv_errors > 0.
        lv_sev  = if_abap_behv_message=>severity-warning.
        lv_text = |Validado: { lv_valid } válidas e { lv_errors } com erro.|.
      ELSE.
        lv_sev  = if_abap_behv_message=>severity-success.
        lv_text = |Validado: { lv_valid } linhas válidas.|.
      ENDIF.
      APPEND VALUE #( %tky = ls_job-%tky
                      %msg = new_message_with_text( severity = lv_sev text = lv_text ) )
        TO reported-job.
    ENDLOOP.

    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_r IN lt_result ( %tky = ls_r-%tky %param = ls_r ) ).
  ENDMETHOD.


  METHOD SetDefaults.
    " Canal FILE, estratégia CREATE (só cria; existente vira erro), status UP
    " (arquivo recebido), tipo do arquivo pela extensão e correlation id.
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job
        FIELDS ( FileName Status CorrelationId )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_job).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_upljob.
    DATA lv_type   TYPE c LENGTH 4.
    DATA lv_status TYPE c LENGTH 2.
    DATA lv_corr   TYPE sysuuid_c36.

    LOOP AT lt_job INTO DATA(ls_job).
      CLEAR: lv_type, lv_status.

      DATA(lv_name) = to_upper( condense( ls_job-FileName ) ).
      IF contains( val = lv_name end = '.XLSX' ).
        lv_type = 'XLSX'.
      ELSEIF contains( val = lv_name end = '.JSON' ).
        lv_type = 'JSON'.
      ELSEIF contains( val = lv_name end = '.CSV' ).
        lv_type = 'CSV'.
      ENDIF.

      lv_status = ls_job-Status.
      IF lv_status IS INITIAL.
        lv_status = 'UP'.
      ENDIF.

      lv_corr = ls_job-CorrelationId.
      IF lv_corr IS INITIAL.
        TRY.
            lv_corr = cl_system_uuid=>create_uuid_c36_static( ).
          CATCH cx_uuid_error.
            CLEAR lv_corr.
        ENDTRY.
      ENDIF.

      APPEND VALUE #( %tky          = ls_job-%tky
                      FileType      = lv_type
                      Status        = lv_status
                      Channel       = 'FILE'
                      Strategy      = 'CREATE'
                      CorrelationId = lv_corr
                      %control      = VALUE #( FileType      = if_abap_behv=>mk-on
                                               Status        = if_abap_behv=>mk-on
                                               Channel       = if_abap_behv=>mk-on
                                               Strategy      = if_abap_behv=>mk-on
                                               CorrelationId = if_abap_behv=>mk-on ) )
        TO lt_update.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateFile.
    " Formato permitido (XLSX ou CSV), arquivo não vazio e até 5 MB (ET cap. 8).
    READ ENTITIES OF zr_txo_upljob IN LOCAL MODE
      ENTITY Job
        FIELDS ( EntityType FileName FileContent )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_job).

    DATA lv_text TYPE string.

    LOOP AT lt_job INTO DATA(ls_job).
      APPEND VALUE #( %tky        = ls_job-%tky
                      %state_area = 'VALIDATE_FILE' )
        TO reported-job.

      CLEAR lv_text.
      DATA(lv_name) = to_upper( condense( ls_job-FileName ) ).
      DATA(lv_size) = xstrlen( ls_job-FileContent ).

      IF NOT ( contains( val = lv_name end = '.XLSX' ) OR contains( val = lv_name end = '.CSV' ) OR contains( val = lv_name end = '.JSON' ) ).
        lv_text = |Formato de arquivo não permitido.|.
      ELSEIF lv_size = 0.
        lv_text = |Arquivo vazio.|.
      ELSEIF lv_size > 5242880.
        lv_text = |Arquivo maior que o limite de 5 MB.|.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_job-%tky ) TO failed-job.
        APPEND VALUE #( %tky        = ls_job-%tky
                        %state_area = 'VALIDATE_FILE'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-FileContent = if_abap_behv=>mk-on )
          TO reported-job.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


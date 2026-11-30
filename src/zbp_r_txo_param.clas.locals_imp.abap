CLASS lsc_zr_txo_param DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_param IMPLEMENTATION.

  METHOD save_modified.
    zcl_txo_audit=>log_rows( iv_type = 'PARAM' iv_key_field = 'PARUUID' iv_action = 'CREATE' it_rows = create-param ).
    zcl_txo_audit=>log_rows( iv_type = 'PARAM' iv_key_field = 'PARUUID' iv_action = 'UPDATE' it_rows = update-param ).
    zcl_txo_audit=>log_rows( iv_type = 'PARAM' iv_key_field = 'PARUUID' iv_action = 'DELETE' it_rows = delete-param ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Param DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Param RESULT result.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Param~SetInitialStatus.

    METHODS NormalizeParam FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Param~NormalizeParam.

    METHODS ValidateParam FOR VALIDATE ON SAVE
      IMPORTING keys FOR Param~ValidateParam.

    METHODS ValidateParamValidity FOR VALIDATE ON SAVE
      IMPORTING keys FOR Param~ValidateParamValidity.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Param~UploadFile.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Param~Atualizar.

    TYPES: BEGIN OF ty_req,
             par_uuid TYPE sysuuid_x16,
             reason   TYPE c LENGTH 500,
           END OF ty_req,
           ty_reqs TYPE STANDARD TABLE OF ty_req WITH EMPTY KEY,
           BEGIN OF ty_res,
             par_uuid TYPE sysuuid_x16,
             text     TYPE string,
           END OF ty_res,
           ty_ress TYPE STANDARD TABLE OF ty_res WITH EMPTY KEY,
           BEGIN OF ty_pl,
             from_status TYPE string,
             to_status   TYPE string,
           END OF ty_pl.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Param RESULT result.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION Param~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Param~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Param~reject RESULT result.
    METHODS run
      IMPORTING iv_op         TYPE string
                it_reqs       TYPE ty_reqs
      RETURNING VALUE(rt_res) TYPE ty_ress.
ENDCLASS.


CLASS lhc_Param IMPLEMENTATION.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera tudo. Substituir por AUTHORITY-CHECK no objeto ZTXO_ORG
    " (ACTVT) quando o IAM (Fase 6) for implementado.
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
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'PARAM' iv_uuid = r-ParUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD run.
    DATA lv_text   TYPE string.
    DATA lv_reason TYPE string.
    DATA lv_target TYPE string.
    DATA ls_pl     TYPE ty_pl.

    LOOP AT it_reqs INTO DATA(ls_req).
      CLEAR: lv_text, lv_reason, ls_pl, lv_target.
      lv_reason = condense( CONV string( ls_req-reason ) ).

      READ ENTITIES OF zr_txo_param IN LOCAL MODE
        ENTITY Param FIELDS ( ParamCode Status )
        WITH VALUE #( ( ParUuid = ls_req-par_uuid %is_draft = if_abap_behv=>mk-off ) )
        RESULT DATA(lt_p).

      IF lt_p IS INITIAL.
        lv_text = `Parâmetro não encontrado ou em rascunho.`.
      ELSE.
        DATA(ls_p) = lt_p[ 1 ].

        CASE iv_op.

          WHEN 'REQUEST'.
            IF ls_p-Status <> 'N'.
              lv_text = `Só parâmetro Novo vai para aprovação.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              MODIFY ENTITIES OF zr_txo_approval
                ENTITY Approval
                  CREATE FIELDS ( ObjectType ObjectUuid ChangeType Reason RequestedBy RequestedAt Status PayloadJson )
                  WITH VALUE #( ( %cid        = |A{ ls_p-ParUuid }|
                                  ObjectType  = `PARAM`
                                  ObjectUuid  = ls_p-ParUuid
                                  ChangeType  = `PARAM_CRITICAL`
                                  Reason      = lv_reason
                                  RequestedBy = sy-uname
                                  RequestedAt = utclong_current( )
                                  Status      = `P`
                                  PayloadJson = `{"from_status":"N","to_status":"A"}` ) )
                MAPPED DATA(ls_m) FAILED DATA(ls_f) REPORTED DATA(ls_r).
              IF ls_m-approval IS NOT INITIAL AND ls_f-approval IS INITIAL.
                MODIFY ENTITIES OF zr_txo_param IN LOCAL MODE
                  ENTITY Param UPDATE FIELDS ( Status )
                  WITH VALUE #( ( ParUuid = ls_p-ParUuid %is_draft = if_abap_behv=>mk-off Status = 'V' ) ).
              ELSE.
                lv_text = `Falha ao registrar a solicitação.`.
              ENDIF.
            ENDIF.

          WHEN 'APPROVE' OR 'REJECT'.
            IF ls_p-Status <> 'V'.
              lv_text = `Parâmetro não está pendente de aprovação.`.
            ELSE.
              SELECT appr_uuid, requested_by, payload_json
                FROM ztxo_approval
                WHERE object_type = 'PARAM'
                  AND object_uuid = @ls_p-ParUuid
                  AND status      = 'P'
                ORDER BY requested_at DESCENDING
                INTO @DATA(ls_ap) UP TO 1 ROWS.
              ENDSELECT.
              IF sy-subrc <> 0.
                lv_text = `Sem solicitação pendente.`.
              ELSEIF ls_ap-requested_by = sy-uname.
                lv_text = `Quem solicitou não pode decidir (SoD).`.
              ELSEIF zcl_txo_auth=>check_org( iv_actvt = '43' ) = abap_false.
                lv_text = `Sem autorização para aprovar.`.
              ELSEIF iv_op = 'REJECT' AND lv_reason IS INITIAL.
                lv_text = `Informe o comentário da rejeição.`.
              ELSE.
                xco_cp_json=>data->from_string( ls_ap-payload_json )->write_to( REF #( ls_pl ) ).
                IF iv_op = 'APPROVE'.
                  lv_target = COND #( WHEN ls_pl-to_status IS NOT INITIAL THEN ls_pl-to_status ELSE `A` ).
                ELSE.
                  lv_target = COND #( WHEN ls_pl-from_status IS NOT INITIAL THEN ls_pl-from_status ELSE `N` ).
                ENDIF.
                MODIFY ENTITIES OF zr_txo_param IN LOCAL MODE
                  ENTITY Param UPDATE FIELDS ( Status )
                  WITH VALUE #( ( ParUuid = ls_p-ParUuid %is_draft = if_abap_behv=>mk-off Status = lv_target ) ).
                MODIFY ENTITIES OF zr_txo_approval
                  ENTITY Approval
                    UPDATE FIELDS ( DecidedBy DecidedAt DecisionComment Status )
                    WITH VALUE #( ( ApprUuid        = ls_ap-appr_uuid
                                    DecidedBy       = sy-uname
                                    DecidedAt       = utclong_current( )
                                    DecisionComment = lv_reason
                                    Status          = COND #( WHEN iv_op = 'APPROVE' THEN 'A' ELSE 'R' ) ) )
                  FAILED DATA(ls_f2) REPORTED DATA(ls_r2).
                IF ls_f2-approval IS NOT INITIAL.
                  lv_text = `Falha ao registrar a decisão.`.
                ENDIF.
              ENDIF.
            ENDIF.

        ENDCASE.
      ENDIF.

      APPEND VALUE #( par_uuid = ls_req-par_uuid text = lv_text ) TO rt_res.
    ENDLOOP.
  ENDMETHOD.


  METHOD requestApproval.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( par_uuid = <k>-ParUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `REQUEST` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY ParUuid = ls_res-par_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-param.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-param.
    ENDLOOP.
    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD approve.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( par_uuid = <k>-ParUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `APPROVE` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY ParUuid = ls_res-par_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-param.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-param.
    ENDLOOP.
    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD reject.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( par_uuid = <k>-ParUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `REJECT` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY ParUuid = ls_res-par_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-param.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-param.
    ENDLOOP.
    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD SetInitialStatus.
    " Todo parâmetro nasce com status N (Novo/Proposto).
    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_par).

    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param FIELDS ( Status ParamCode ) WITH CORRESPONDING #( keys )
      RESULT lt_par.
    DELETE lt_par WHERE Status IS NOT INITIAL.
    CHECK lt_par IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_par IN lt_par
                      ( %tky   = ls_par-%tky
                        Status = COND #( WHEN zcl_txo_status=>is_critical_param( ls_par-ParamCode ) = abap_true THEN 'N' ELSE 'A' ) ) ).
  ENDMETHOD.


  METHOD NormalizeParam.
    " Tipo de escopo, código e tipo de dado em maiúsculas; chave do escopo sem máscara
    " (ROOT e CNPJ em maiúsculas; IE no formato CNPJ14/UF). Também resolve o UUID do
    " escopo (campo derivado). Só grava quando algo muda (evita disparar a si mesma).
    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param
        FIELDS ( ScopeType ScopeKey ScopeUuid ParamCode DataType )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_par).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_param.
    DATA lv_scope  TYPE c LENGTH 10.
    DATA lv_key    TYPE c LENGTH 40.
    DATA lv_code   TYPE c LENGTH 40.
    DATA lv_dtype  TYPE c LENGTH 1.
    DATA lv_uuid   TYPE sysuuid_x16.
    DATA lv_root8  TYPE c LENGTH 8.
    DATA lv_cnpj14 TYPE c LENGTH 14.
    DATA lv_uf2    TYPE c LENGTH 2.

    LOOP AT lt_par INTO DATA(ls_par).
      lv_scope = to_upper( condense( ls_par-ScopeType ) ).
      lv_code  = to_upper( condense( ls_par-ParamCode ) ).
      lv_dtype = to_upper( condense( ls_par-DataType ) ).

      DATA(lv_k) = to_upper( condense( ls_par-ScopeKey ) ).
      CASE lv_scope.
        WHEN 'ROOT' OR 'CNPJ'.
          lv_k = zcl_txo_cnpj=>normalize( lv_k ).
        WHEN 'IE'.
          IF matches( val = lv_k pcre = `.*/[A-Z]{2}` ).
            DATA(lv_pos) = strlen( lv_k ) - 3.
            lv_k = zcl_txo_cnpj=>normalize( substring( val = lv_k off = 0 len = lv_pos ) )
                   && `/` && substring( val = lv_k off = lv_pos + 1 len = 2 ).
          ENDIF.
        WHEN OTHERS.
          lv_k = replace( val = lv_k pcre = `\s` with = `` occ = 0 ).
      ENDCASE.
      lv_key = lv_k.

      " UUID do escopo (versão mais recente do registro): só informativo
      CLEAR lv_uuid.
      CASE lv_scope.
        WHEN 'ROOT'.
          lv_root8 = lv_key.
          SELECT root_uuid FROM ztxo_root WHERE root_cnpj = @lv_root8
            ORDER BY valid_from DESCENDING INTO @lv_uuid UP TO 1 ROWS.
          ENDSELECT.
        WHEN 'CNPJ'.
          lv_cnpj14 = lv_key.
          SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = @lv_cnpj14
            ORDER BY valid_from DESCENDING INTO @lv_uuid UP TO 1 ROWS.
          ENDSELECT.
        WHEN 'IE'.
          IF matches( val = lv_key pcre = `[0-9A-Z]{14}/[A-Z]{2}` ).
            lv_cnpj14 = substring( val = lv_key off = 0 len = 14 ).
            lv_uf2    = substring( val = lv_key off = 15 len = 2 ).
            SELECT i~ie_uuid
              FROM ztxo_ie AS i
              INNER JOIN ztxo_cnpj AS c ON i~cnpj_uuid = c~cnpj_uuid
              WHERE c~cnpj = @lv_cnpj14 AND i~uf = @lv_uf2
              ORDER BY i~valid_from DESCENDING
              INTO @lv_uuid UP TO 1 ROWS.
            ENDSELECT.
          ENDIF.
      ENDCASE.

      IF lv_scope <> ls_par-ScopeType OR lv_key <> ls_par-ScopeKey OR lv_code <> ls_par-ParamCode
         OR lv_dtype <> ls_par-DataType OR lv_uuid <> ls_par-ScopeUuid.
        APPEND VALUE #( %tky      = ls_par-%tky
                        ScopeType = lv_scope
                        ScopeKey  = lv_key
                        ScopeUuid = lv_uuid
                        ParamCode = lv_code
                        DataType  = lv_dtype
                        %control  = VALUE #(
                          ScopeType = COND #( WHEN lv_scope <> ls_par-ScopeType THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          ScopeKey  = COND #( WHEN lv_key   <> ls_par-ScopeKey  THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          ScopeUuid = COND #( WHEN lv_uuid  <> ls_par-ScopeUuid THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          ParamCode = COND #( WHEN lv_code  <> ls_par-ParamCode THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          DataType  = COND #( WHEN lv_dtype <> ls_par-DataType  THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off ) ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateParam.
    " ORG-VAL-031: código na lista PARAM_CODE. ORG-VAL-032: o escopo existe.
    " ORG-VAL-033: o valor respeita o tipo de dado (S texto, N número,
    " B booleano TRUE/FALSE, D data).
    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param
        FIELDS ( ScopeType ScopeKey ParamCode ParamValue DataType )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_par).

    DATA lv_text   TYPE string.
    DATA lv_key    TYPE string.
    DATA lv_val    TYPE string.
    DATA lv_ok     TYPE abap_boolean.
    DATA lv_root8  TYPE c LENGTH 8.
    DATA lv_cnpj14 TYPE c LENGTH 14.
    DATA lv_uf2    TYPE c LENGTH 2.
    DATA lv_code30 TYPE c LENGTH 30.
    DATA lv_date   TYPE d.
    DATA lv_state  TYPE c LENGTH 1.

    LOOP AT lt_par INTO DATA(ls_par).
      APPEND VALUE #( %tky        = ls_par-%tky
                      %state_area = 'VALIDATE_PARAM' )
        TO reported-param.

      CLEAR: lv_text, lv_ok.
      lv_key = condense( ls_par-ScopeKey ).
      lv_val = condense( ls_par-ParamValue ).

      CASE ls_par-ScopeType.
        WHEN 'GLOBAL'.
          IF lv_key IS NOT INITIAL.
            lv_text = |Escopo GLOBAL não usa chave.|.
          ENDIF.
        WHEN 'ROOT'.
          IF NOT matches( val = lv_key pcre = `[0-9A-Z]{8}` ).
            lv_text = |Chave da raiz: informe 8 caracteres.|.
          ELSE.
            lv_root8 = lv_key.
            SELECT SINGLE @abap_true FROM ztxo_root
              WHERE root_cnpj = @lv_root8 AND status IN ( 'N', 'V', 'A' ) INTO @lv_ok.
            IF sy-subrc <> 0.
              lv_text = |Raiz não cadastrada.|.
            ENDIF.
          ENDIF.
        WHEN 'CNPJ'.
          IF zcl_txo_cnpj=>is_valid( lv_key ) = abap_false.
            lv_text = |Chave do CNPJ inválida.|.
          ELSE.
            lv_cnpj14 = lv_key.
            SELECT SINGLE @abap_true FROM ztxo_cnpj
              WHERE cnpj = @lv_cnpj14 AND status IN ( 'N', 'V', 'A' ) INTO @lv_ok.
            IF sy-subrc <> 0.
              lv_text = |CNPJ não cadastrado.|.
            ENDIF.
          ENDIF.
        WHEN 'IE'.
          IF NOT matches( val = lv_key pcre = `[0-9A-Z]{14}/[A-Z]{2}` ).
            lv_text = |Chave da IE: use CNPJ14/UF.|.
          ELSE.
            lv_cnpj14 = substring( val = lv_key off = 0 len = 14 ).
            lv_uf2    = substring( val = lv_key off = 15 len = 2 ).
            SELECT SINGLE @abap_true
              FROM ztxo_ie AS i
              INNER JOIN ztxo_cnpj AS c ON i~cnpj_uuid = c~cnpj_uuid
              WHERE c~cnpj = @lv_cnpj14 AND i~uf = @lv_uf2 AND i~status IN ( 'N', 'V', 'A' )
              INTO @lv_ok.
            IF sy-subrc <> 0.
              lv_text = |IE não cadastrada.|.
            ENDIF.
          ENDIF.
        WHEN OTHERS.
          lv_text = |Escopo: use GLOBAL, ROOT, CNPJ ou IE.|.
      ENDCASE.

      IF lv_text IS INITIAL.
        IF ls_par-ParamCode IS INITIAL.
          lv_text = |Informe o código do parâmetro.|.
        ELSE.
          lv_code30 = ls_par-ParamCode.
          SELECT SINGLE @abap_true FROM ztxo_codelist
            WHERE list_name = 'PARAM_CODE' AND code = @lv_code30 AND is_active = 'X' INTO @lv_ok.
          IF sy-subrc <> 0.
            lv_text = |Parâmetro não cadastrado na lista.|.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS INITIAL.
        CASE ls_par-DataType.
          WHEN 'S'.
            IF lv_val IS INITIAL.
              lv_text = |Informe o valor.|.
            ENDIF.
          WHEN 'N'.
            IF NOT matches( val = lv_val pcre = `-?\d+([.,]\d+)?` ).
              lv_text = |Valor não respeita o tipo N (número).|.
            ENDIF.
          WHEN 'B'.
            IF to_upper( lv_val ) <> 'TRUE' AND to_upper( lv_val ) <> 'FALSE'.
              lv_text = |Valor não respeita o tipo B (TRUE/FALSE).|.
            ENDIF.
          WHEN 'D'.
            zcl_txo_load_util=>parse_date( EXPORTING iv_text = lv_val IMPORTING ev_date = lv_date ev_state = lv_state ).
            IF lv_state <> 'O'.
              lv_text = |Valor não respeita o tipo D (data).|.
            ENDIF.
          WHEN OTHERS.
            lv_text = |Tipo de dado: use S, N, B ou D.|.
        ENDCASE.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_par-%tky ) TO failed-param.
        APPEND VALUE #( %tky        = ls_par-%tky
                        %state_area = 'VALIDATE_PARAM'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-ParamValue = if_abap_behv=>mk-on )
          TO reported-param.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateParamValidity.
    " ORG-VAL-034: o mesmo parâmetro (escopo + chave + código) não pode ter vigências
    " sobrepostas. Confere contra os registros gravados e entre os desta gravação.
    READ ENTITIES OF zr_txo_param IN LOCAL MODE
      ENTITY Param
        FIELDS ( ScopeType ScopeKey ParamCode ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_par).

    DATA lv_text   TYPE string.
    DATA lv_cnt    TYPE i.
    DATA lv_init   TYPE d.
    DATA lv_scope  TYPE c LENGTH 10.
    DATA lv_skey   TYPE c LENGTH 40.
    DATA lv_pcode  TYPE c LENGTH 40.

    LOOP AT lt_par INTO DATA(ls_par).
      APPEND VALUE #( %tky        = ls_par-%tky
                      %state_area = 'VALIDATE_PARAM_VALIDITY' )
        TO reported-param.

      CLEAR lv_text.

      IF zcl_txo_validity=>is_valid_range( iv_from = ls_par-ValidFrom iv_to = ls_par-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        " Contra o que já está gravado
        lv_scope = ls_par-ScopeType.
        lv_skey  = ls_par-ScopeKey.
        lv_pcode = ls_par-ParamCode.
        DATA(lv_to_eff) = zcl_txo_validity=>end_of( ls_par-ValidTo ).
        SELECT COUNT( * )
          FROM ztxo_param
          WHERE scope_type  =  @lv_scope
            AND scope_key   =  @lv_skey
            AND param_code  =  @lv_pcode
            AND par_uuid    <> @ls_par-ParUuid
            AND status      IN ( 'N', 'V', 'A' )
            AND valid_from  <= @lv_to_eff
            AND ( valid_to = @lv_init OR valid_to >= @ls_par-ValidFrom )
          INTO @lv_cnt.
        IF lv_cnt > 0.
          lv_text = |Parâmetro com vigência sobreposta.|.
        ELSE.
          " Entre os registros desta mesma gravação
          LOOP AT lt_par INTO DATA(ls_oth)
               WHERE ParUuid   <> ls_par-ParUuid
                 AND ScopeType  = ls_par-ScopeType
                 AND ScopeKey   = ls_par-ScopeKey
                 AND ParamCode  = ls_par-ParamCode.
            IF zcl_txo_validity=>overlaps( iv_from1 = ls_par-ValidFrom
                                           iv_to1   = ls_par-ValidTo
                                           iv_from2 = ls_oth-ValidFrom
                                           iv_to2   = ls_oth-ValidTo ) = abap_true.
              lv_text = |Parâmetro com vigência sobreposta.|.
              EXIT.
            ENDIF.
          ENDLOOP.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_par-%tky ) TO failed-param.
        APPEND VALUE #( %tky        = ls_par-%tky
                        %state_area = 'VALIDATE_PARAM_VALIDITY'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-param.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD UploadFile.
    " Botão "Carregar arquivo" da lista de parâmetros: cria o job de carga (PARAM).
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'PARAM'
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
          TO reported-param.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-param.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text ) )
          TO reported-param.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


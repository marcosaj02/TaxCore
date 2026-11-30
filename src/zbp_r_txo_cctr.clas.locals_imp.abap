CLASS lsc_zr_txo_cctr DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_cctr IMPLEMENTATION.

  METHOD save_modified.
    zcl_txo_audit=>log_rows( iv_type = 'CCTR' iv_key_field = 'CCTRUUID' iv_action = 'CREATE' it_rows = create-cctr ).
    zcl_txo_audit=>log_rows( iv_type = 'CCTR' iv_key_field = 'CCTRUUID' iv_action = 'UPDATE' it_rows = update-cctr ).
    zcl_txo_audit=>log_rows( iv_type = 'CCTR' iv_key_field = 'CCTRUUID' iv_action = 'DELETE' it_rows = delete-cctr ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Cctr DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Cctr RESULT result.

    METHODS SetDefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Cctr~SetDefaults.

    METHODS ValidateCctr FOR VALIDATE ON SAVE
      IMPORTING keys FOR Cctr~ValidateCctr.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Cctr~UploadFile.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Cctr~Atualizar.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Cctr RESULT result.
ENDCLASS.


CLASS lhc_Cctr IMPLEMENTATION.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera tudo (IAM na Fase 6).
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-Edit = if_abap_behv=>mk-on.
      result-%action-Edit = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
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


  METHOD SetDefaults.
    READ ENTITIES OF zr_txo_cctr IN LOCAL MODE
      ENTITY Cctr
        FIELDS ( Status Origin ControllingArea CostCenter CompanyCode ProfitCenter )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cc).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_cctr.
    LOOP AT lt_cc INTO DATA(ls_cc).
      DATA(lv_area)   = to_upper( condense( ls_cc-ControllingArea ) ).
      DATA(lv_cctr)   = to_upper( condense( ls_cc-CostCenter ) ).
      DATA(lv_comp)   = to_upper( condense( ls_cc-CompanyCode ) ).
      DATA(lv_profit) = to_upper( condense( ls_cc-ProfitCenter ) ).
      DATA(lv_status) = COND #( WHEN ls_cc-Status IS INITIAL THEN 'A' ELSE ls_cc-Status ).
      DATA(lv_origin) = COND #( WHEN ls_cc-Origin IS INITIAL THEN 'U' ELSE ls_cc-Origin ).

      IF lv_area <> ls_cc-ControllingArea OR lv_cctr <> ls_cc-CostCenter OR lv_comp <> ls_cc-CompanyCode
         OR lv_profit <> ls_cc-ProfitCenter OR lv_status <> ls_cc-Status OR lv_origin <> ls_cc-Origin.
        APPEND VALUE #( %tky            = ls_cc-%tky
                        ControllingArea = lv_area
                        CostCenter      = lv_cctr
                        CompanyCode     = lv_comp
                        ProfitCenter    = lv_profit
                        Status          = lv_status
                        Origin          = lv_origin
                        %control        = VALUE #( ControllingArea = if_abap_behv=>mk-on
                                                   CostCenter = if_abap_behv=>mk-on
                                                   CompanyCode = if_abap_behv=>mk-on
                                                   ProfitCenter = if_abap_behv=>mk-on
                                                   Status = if_abap_behv=>mk-on
                                                   Origin = if_abap_behv=>mk-on ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.
    MODIFY ENTITIES OF zr_txo_cctr IN LOCAL MODE
      ENTITY Cctr
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateCctr.
    " ORG-VAL-053: empresa ativa; área de controladoria obrigatória; código único
    " por área e vigência.
    READ ENTITIES OF zr_txo_cctr IN LOCAL MODE
      ENTITY Cctr
        FIELDS ( ControllingArea CostCenter CostCenterName CompanyCode ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cc).

    DATA lv_text  TYPE string.
    DATA lv_cnt   TYPE i.
    DATA lv_init  TYPE d.
    DATA lv_ok    TYPE abap_boolean.
    DATA lv_comp4 TYPE c LENGTH 4.
    DATA lv_area4 TYPE c LENGTH 4.
    DATA lv_cc10  TYPE c LENGTH 10.

    LOOP AT lt_cc INTO DATA(ls_cc).
      CLEAR lv_text.
      lv_comp4 = ls_cc-CompanyCode.
      lv_area4 = ls_cc-ControllingArea.
      lv_cc10  = ls_cc-CostCenter.

      IF NOT matches( val = condense( ls_cc-ControllingArea ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Área de controladoria: até 4 caracteres.|.
      ELSEIF NOT matches( val = condense( ls_cc-CostCenter ) pcre = `[0-9A-Z]{1,10}` ).
        lv_text = |Centro de custo: até 10 letras ou números.|.
      ELSEIF ls_cc-CostCenterName IS INITIAL.
        lv_text = |Informe o nome do centro de custo.|.
      ELSEIF ls_cc-ValidTo IS NOT INITIAL AND ls_cc-ValidTo < cl_abap_context_info=>get_system_date( )
         AND zcl_txo_del_guard=>reason( iv_entity = 'CCTR' iv_uuid = ls_cc-CctrUuid ) IS NOT INITIAL.
        lv_text = |Em uso: não encerre a vigência.|.
      ELSEIF zcl_txo_validity=>is_valid_range( iv_from = ls_cc-ValidFrom iv_to = ls_cc-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        SELECT SINGLE @abap_true FROM ztxo_comp
          WHERE company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
        IF sy-subrc <> 0.
          lv_text = |Empresa não cadastrada ou inativa.|.
        ELSE.
          DATA(lv_to_eff) = zcl_txo_validity=>end_of( ls_cc-ValidTo ).
          SELECT COUNT( * )
            FROM ztxo_cctr
            WHERE controlling_area =  @lv_area4
              AND cost_center      =  @lv_cc10
              AND cctr_uuid        <> @ls_cc-CctrUuid
              AND status           IN ( 'A', 'N', 'V' )
              AND valid_from       <= @lv_to_eff
              AND ( valid_to = @lv_init OR valid_to >= @ls_cc-ValidFrom )
            INTO @lv_cnt.
          IF lv_cnt > 0.
            lv_text = |Centro de custo já cadastrado na vigência.|.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_cc-%tky ) TO failed-cctr.
        APPEND VALUE #( %tky = ls_cc-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text )
                        %element-CostCenter = if_abap_behv=>mk-on )
          TO reported-cctr.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_cctr IN LOCAL MODE
      ENTITY Cctr FIELDS ( CctrUuid ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'CCTR' iv_uuid = r-CctrUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD UploadFile.
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'CCTR'
                  iv_file_name   = CONV string( ls_key-%param-_File-FileName )
                  iv_mime_type   = CONV string( ls_key-%param-_File-MimeType )
                  iv_content     = ls_key-%param-_File-FileContent
        IMPORTING ev_ok          = DATA(lv_ok2)
                  ev_text        = DATA(lv_text2) ).

      IF lv_ok2 = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                      text     = lv_text2 ) )
          TO reported-cctr.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-cctr.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text2 ) )
          TO reported-cctr.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


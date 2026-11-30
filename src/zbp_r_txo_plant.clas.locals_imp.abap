CLASS lsc_zr_txo_plant DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_plant IMPLEMENTATION.

  METHOD save_modified.
    zcl_txo_audit=>log_rows( iv_type = 'PLANT' iv_key_field = 'PLANTUUID' iv_action = 'CREATE' it_rows = create-plant ).
    zcl_txo_audit=>log_rows( iv_type = 'PLANT' iv_key_field = 'PLANTUUID' iv_action = 'UPDATE' it_rows = update-plant ).
    zcl_txo_audit=>log_rows( iv_type = 'PLANT' iv_key_field = 'PLANTUUID' iv_action = 'DELETE' it_rows = delete-plant ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Plant DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS gc_ufs TYPE string VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Plant RESULT result.

    METHODS SetDefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Plant~SetDefaults.

    METHODS ValidatePlant FOR VALIDATE ON SAVE
      IMPORTING keys FOR Plant~ValidatePlant.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Plant~UploadFile.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Plant~Atualizar.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Plant RESULT result.
ENDCLASS.


CLASS lhc_Plant IMPLEMENTATION.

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
    READ ENTITIES OF zr_txo_plant IN LOCAL MODE
      ENTITY Plant
        FIELDS ( Status Origin Plant CompanyCode Uf ValuationArea )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_pl).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_plant.
    LOOP AT lt_pl INTO DATA(ls_pl).
      DATA(lv_plant)  = to_upper( condense( ls_pl-Plant ) ).
      DATA(lv_comp)   = to_upper( condense( ls_pl-CompanyCode ) ).
      DATA(lv_uf)     = to_upper( condense( ls_pl-Uf ) ).
      DATA(lv_val)    = to_upper( condense( ls_pl-ValuationArea ) ).
      DATA(lv_status) = COND #( WHEN ls_pl-Status IS INITIAL THEN 'A' ELSE ls_pl-Status ).
      DATA(lv_origin) = COND #( WHEN ls_pl-Origin IS INITIAL THEN 'U' ELSE ls_pl-Origin ).

      IF lv_plant <> ls_pl-Plant OR lv_comp <> ls_pl-CompanyCode OR lv_uf <> ls_pl-Uf
         OR lv_val <> ls_pl-ValuationArea OR lv_status <> ls_pl-Status OR lv_origin <> ls_pl-Origin.
        APPEND VALUE #( %tky          = ls_pl-%tky
                        Plant         = lv_plant
                        CompanyCode   = lv_comp
                        Uf            = lv_uf
                        ValuationArea = lv_val
                        Status        = lv_status
                        Origin        = lv_origin
                        %control      = VALUE #( Plant = if_abap_behv=>mk-on
                                                 CompanyCode = if_abap_behv=>mk-on
                                                 Uf = if_abap_behv=>mk-on
                                                 ValuationArea = if_abap_behv=>mk-on
                                                 Status = if_abap_behv=>mk-on
                                                 Origin = if_abap_behv=>mk-on ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.
    MODIFY ENTITIES OF zr_txo_plant IN LOCAL MODE
      ENTITY Plant
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidatePlant.
    " ORG-VAL-052: a empresa existe e está ativa; centro único por empresa e vigência.
    READ ENTITIES OF zr_txo_plant IN LOCAL MODE
      ENTITY Plant
        FIELDS ( Plant PlantName CompanyCode Uf ValuationArea ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_pl).

    DATA lv_text  TYPE string.
    DATA lv_cnt   TYPE i.
    DATA lv_init  TYPE d.
    DATA lv_ok    TYPE abap_boolean.
    DATA lv_comp4 TYPE c LENGTH 4.
    DATA lv_pl4   TYPE c LENGTH 4.

    LOOP AT lt_pl INTO DATA(ls_pl).
      CLEAR lv_text.
      lv_comp4 = ls_pl-CompanyCode.
      lv_pl4   = ls_pl-Plant.

      IF NOT matches( val = condense( ls_pl-Plant ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Centro: use até 4 letras ou números.|.
      ELSEIF ls_pl-PlantName IS INITIAL.
        lv_text = |Informe o nome do centro.|.
      ELSEIF ls_pl-Uf IS NOT INITIAL AND zcl_txo_region=>is_active_uf( ls_pl-Uf ) = abap_false.
        lv_text = |UF inválida ou inativa.|.
      ELSEIF ls_pl-ValidTo IS NOT INITIAL AND ls_pl-ValidTo < cl_abap_context_info=>get_system_date( )
         AND zcl_txo_del_guard=>reason( iv_entity = 'PLANT' iv_uuid = ls_pl-PlantUuid ) IS NOT INITIAL.
        lv_text = |Em uso: não encerre a vigência.|.
      ELSEIF zcl_txo_validity=>is_valid_range( iv_from = ls_pl-ValidFrom iv_to = ls_pl-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        SELECT SINGLE @abap_true FROM ztxo_comp
          WHERE company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
        IF sy-subrc <> 0.
          lv_text = |Empresa não cadastrada ou inativa.|.
        ELSE.
          DATA(lv_to_eff) = zcl_txo_validity=>end_of( ls_pl-ValidTo ).
          SELECT COUNT( * )
            FROM ztxo_plant
            WHERE company_code =  @lv_comp4
              AND plant        =  @lv_pl4
              AND plant_uuid   <> @ls_pl-PlantUuid
              AND status       IN ( 'A', 'N', 'V' )
              AND valid_from   <= @lv_to_eff
              AND ( valid_to = @lv_init OR valid_to >= @ls_pl-ValidFrom )
            INTO @lv_cnt.
          IF lv_cnt > 0.
            lv_text = |Centro já cadastrado na vigência.|.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_pl-%tky ) TO failed-plant.
        APPEND VALUE #( %tky = ls_pl-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text )
                        %element-Plant = if_abap_behv=>mk-on )
          TO reported-plant.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_plant IN LOCAL MODE
      ENTITY Plant FIELDS ( PlantUuid ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'PLANT' iv_uuid = r-PlantUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD UploadFile.
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'PLANT'
                  iv_file_name   = CONV string( ls_key-%param-_File-FileName )
                  iv_mime_type   = CONV string( ls_key-%param-_File-MimeType )
                  iv_content     = ls_key-%param-_File-FileContent
        IMPORTING ev_ok          = DATA(lv_ok2)
                  ev_text        = DATA(lv_text2) ).

      IF lv_ok2 = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                      text     = lv_text2 ) )
          TO reported-plant.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-plant.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text2 ) )
          TO reported-plant.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


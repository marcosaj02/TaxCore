CLASS zcl_txo_load_start DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Cria um job de carga (ZR_TXO_UPLJOB) a partir do arquivo enviado pelo botão
    " "Carregar arquivo" de uma lista. A leitura e a validação do conteúdo
    " (etapa 2) partem do job criado aqui. As regras do arquivo (formato,
    " tamanho) são impostas pela validação ValidateFile do próprio job.
    "
    " iv_entity_type: ROOT, CNPJ ou CODELIST (domínio ZTXO_DO_UPLENT)
    CLASS-METHODS create_job
      IMPORTING iv_entity_type TYPE string
                iv_file_name   TYPE string
                iv_mime_type   TYPE string
                iv_content     TYPE xstring
      EXPORTING ev_ok          TYPE abap_boolean
                ev_text        TYPE string.
ENDCLASS.



CLASS ZCL_TXO_LOAD_START IMPLEMENTATION.


  METHOD create_job.
    ev_ok = abap_false.
    CLEAR ev_text.

    IF iv_content IS INITIAL.
      ev_text = |Nenhum arquivo informado.|.
      RETURN.
    ENDIF.

    MODIFY ENTITIES OF zr_txo_upljob
      ENTITY Job
        CREATE FIELDS ( EntityType FileName MimeType FileContent )
        WITH VALUE #( ( %cid        = 'UPLOAD1'
                        EntityType  = iv_entity_type
                        FileName    = iv_file_name
                        MimeType    = iv_mime_type
                        FileContent = iv_content ) )
      MAPPED   DATA(ls_mapped)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    IF ls_failed-job IS NOT INITIAL.
      ev_text = |Não foi possível criar a carga.|.
      RETURN.
    ENDIF.

    ev_ok   = abap_true.
    ev_text = |Arquivo recebido. Veja em Cargas em massa.|.
  ENDMETHOD.
ENDCLASS.

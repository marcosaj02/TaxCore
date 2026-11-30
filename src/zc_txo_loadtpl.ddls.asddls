@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Modelos de carga para download'
@Metadata.allowExtensions: true
define view entity ZC_TXO_LOADTPL
  as select from ztxo_loadtpl
{
  key entity_type  as EntityType,

      @Semantics.largeObject: {
        mimeType: 'MimeType',
        fileName: 'FileName',
        contentDispositionPreference: #ATTACHMENT
      }
      file_content as FileContent,

      file_name    as FileName,

      @Semantics.mimeType: true
      mime_type    as MimeType,

      generated_at as GeneratedAt,
      generated_by as GeneratedBy
}

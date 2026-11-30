@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Job de carga massiva'
define root view entity ZR_TXO_UPLJOB
  as select from ztxo_upljob
  composition [0..*] of ZR_TXO_UPLITEM as _Item
{
  key job_uuid              as JobUuid,
      entity_type           as EntityType,
      channel               as Channel,

      @Semantics.largeObject: {
        mimeType: 'MimeType',
        fileName: 'FileName',
        contentDispositionPreference: #ATTACHMENT
      }
      file_content          as FileContent,
      file_name             as FileName,
      file_type             as FileType,

      @Semantics.mimeType: true
      mime_type             as MimeType,

      strategy              as Strategy,
      status                as Status,
      total_rows            as TotalRows,
      valid_rows            as ValidRows,
      error_rows            as ErrorRows,
      started_at            as StartedAt,
      finished_at           as FinishedAt,
      error_text            as ErrorText,
      correlation_id        as CorrelationId,

      @Semantics.user.createdBy: true
      created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at            as CreatedAt,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,

      _Item
}

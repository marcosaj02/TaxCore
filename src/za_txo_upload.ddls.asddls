@EndUserText.label: 'Arquivo do upload de carga massiva'
define root abstract entity ZA_TXO_UPLOAD
{
  @EndUserText.label: 'Arquivo (XLSX, CSV ou JSON)'
  @Semantics.largeObject: {
    mimeType: 'MimeType',
    fileName: 'FileName',
    contentDispositionPreference: #INLINE
  }
  FileContent : abap.rawstring(0);

  @Semantics.mimeType: true
  @EndUserText.label: 'Tipo MIME'
  MimeType    : abap.char(128);

  @EndUserText.label: 'Nome do arquivo'
  FileName    : abap.char(255);
}

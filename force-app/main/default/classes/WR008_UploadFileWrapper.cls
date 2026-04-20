/**
* @File Name        :  WR008_UploadFileWrapper
* @Description      :  Wrapper class for uploading files.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Wrappers
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public class WR008_UploadFileWrapper {

    @AuraEnabled public String fileLabel {get; set;}
    @AuraEnabled public String finishUploadSuccessMessage {get; set;}
    @AuraEnabled public Boolean alreadyUploaded {get; set;}
    @AuraEnabled public String contentDocumentId {get; set;}
    @AuraEnabled public String fieldAPIName {get; set;}//Field api name to be concatenated in file name EX : 'Attestation RIB_' + fieldAPIName
    
    public WR008_UploadFileWrapper(){}
}
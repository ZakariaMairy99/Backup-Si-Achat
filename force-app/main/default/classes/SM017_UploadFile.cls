/**
* @File Name        :  SM017_UploadFile
* @Description      :  Service manager 009  for Compoment Upload File.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			 					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
public with sharing class SM017_UploadFile {
    private final static String CLASS_NAME = 'SM017_UploadFile';
  
        /**
* @Description      :  
* @Author           :   D&A TECHNOLOGIES
* @date             :    
* @Param            :   
* @Return           :   void
* @Modification Log :
* 1.0       			 					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
        public static String getListContentDocument(Id recordId,String str){
        Set<id> lstConDocs = new Set<id>();
        String recordId2=null;
        for(ContentDocumentLink cntLink :DM022_ContentDocument.getListContenDocumentLinkByIds(recordId)){
            lstConDocs.add(cntLink.ContentDocumentId);
        }
        if(!lstConDocs.isEmpty()) {
            list<ContentVersion> listContentVersion =DM022_ContentDocument.getListByIds(lstConDocs,str);
            if(listContentVersion.size()>0){
                recordId2=listContentVersion[listContentVersion.size()-1].ContentDocumentId;
            }
        }
        return recordId2;
    }  
}
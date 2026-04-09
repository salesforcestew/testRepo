/**
 * Class for handling attachments that are inserted by Conga Composer and Orchestrate,
 * for a Direct To Prescriber record.
 */
public class AttachmentDToPTriggerHandler {
    public AttachmentDToPTriggerHandler(){   
    }

    /**
     * Handles changes on DirectToPrescriber after an Attachment is inserted.
     *
     * @param attachments - A list of attachments.
     */
    public void afterInsert(List<Attachment> attachments) {
        handleProcessForDirectToPrescriber(attachments);
        //System.debug('**** Attachment handler - line 16'+attachments);
    }
    
    /**
     * Handles Direct To Prescriber updates on an attachment
     */
    private void handleProcessForDirectToPrescriber(List<Attachment> attachments){
        List<PrescriberDocument__c> prescriberDocuments = getPrescriberDocumentsFromAttachments(attachments);
        
        DToPFaxPrescriberHandler handlerInstance = new DToPFaxPrescriberHandler();
        handlerInstance.sendFaxes(prescriberDocuments);
    }
    
    /*
     * Gets the PrescriberDocument__c that are associated to the attachments provided.
     * 
     * @param attachments - A list of attachments to extract Id's from.
     * 
     * @returns List<PrescriberDocument__c> - a list of PrescriberDocument__c.
     */ 
    private static List<PrescriberDocument__c> getPrescriberDocumentsFromAttachments(
        List<Attachment> attachments
    ){
        List<Id> prescriberDocumentIds = new List<Id>();
        for (Attachment attachment : attachments) {
            if (attachment.ParentId.getSobjectType() == PrescriberDocument__c.getSObjectType()) {
                prescriberDocumentIds.add(attachment.ParentId);
            }
        }

        List<PrescriberDocument__c> prescriberDocuments = [
            SELECT Id, Status__c, Type__c
            FROM PrescriberDocument__c
            WHERE Id IN :prescriberDocumentIds
        ];

        return prescriberDocuments;
        }
}
public class AccountTriggerHandler{
    
    //Updates account's monthly members eligible number, if less than contract number 
    public static void updatesMembersEligible(List<Account> accounts){
        for(Account account: accounts){
            if(account.ValidateMembersEligible__c == True )
            {
                if(account.Members_Eligible__c < account.MinimumMembersAsPerContract__c)
                    account.Members_Eligible__c = account.MinimumMembersAsPerContract__c;
            }
        }   
    }
    
    public static void afterUpdate(Map<Id,Account> newMap, Map<Id,Account> oldMap){
        List<Account> accounts = new List<Account>();
       
        for(Account acc : newMap.values()) {
            if( acc.DoNotGenerateUsage__c == false &&
                acc.MembersEligibleBillableStartDate__c != oldMap.get(acc.Id).MembersEligibleBillableStartDate__c &&
                acc.MembersEligibleBillableEndDate__c != oldMap.get(acc.Id).MembersEligibleBillableEndDate__c &&
                acc.MembersEligibleBillableStartDate__c != null && acc.MembersEligibleBillableEndDate__c != null && acc.Members_Eligible__c != null) {
                accounts.add(acc);
            }
        }
        
        if(!accounts.isEmpty())
            createUsageRecord(accounts);
    }

    public static void createUsageRecord(List<Account> accounts){
        List<blng__Usage__c> usageRecordsToInsert = new List<blng__Usage__c>();
        Set<String> uniqueKeySet = new Set<String>();
        Map<string, blng__UsageSummary__c> keyToUsageSumMap = new Map<string, blng__UsageSummary__c>();
        
        for(Account acc : accounts){            
             String Key = acc.Id + '-' + String.valueOf(acc.MembersEligibleBillableStartDate__c) + '-' + String.valueOf(acc.MembersEligibleBillableEndDate__c);
            uniqueKeySet.add(Key);                          
        }
        System.debug('uniqueKeySet------------'+uniqueKeySet); 
        /*List<blng__UsageSummary__c> usageSummaryRec = [SELECT Id, blng__MatchingId__c, blng__OrderItemConsumptionSchedule__r.SBQQ__MatchingAttribute__c FROM blng__UsageSummary__c WHERE UniqueKey__c IN :uniqueKeySet];*/
        
        for(blng__UsageSummary__c usageSummaryRec : [SELECT Id, Account_Members_Eligible__c, blng__MatchingId__c, blng__OrderItemConsumptionSchedule__r.SBQQ__MatchingAttribute__c, blng__SummaryStartDate__c, blng__SummaryEndDate__c, blng__Account__c, blng__OrderProduct__c, blng__OrderProduct__r.Product2Id FROM blng__UsageSummary__c  WHERE UniqueKey__c IN :uniqueKeySet ORDER BY CreatedDate DESC]){
            string key = usageSummaryRec.blng__Account__c + '-' + usageSummaryRec.blng__OrderProduct__c;
            if(!keyToUsageSumMap.containsKey(key))
                keyToUsageSumMap.put(key, usageSummaryRec);
        }
        
        if(!keyToUsageSumMap.isEmpty()){
            for(blng__UsageSummary__c usageSummaryRec : keyToUsageSumMap.values()){
                blng__Usage__c usageRec = new blng__Usage__c(blng__MatchingAttribute__c = usageSummaryRec.blng__OrderItemConsumptionSchedule__r.SBQQ__MatchingAttribute__c,  blng__Quantity__c = usageSummaryRec.Account_Members_Eligible__c, 
                                                                blng__MatchingId__c = usageSummaryRec.blng__MatchingId__c, blng__StartDateTime__c= usageSummaryRec.blng__SummaryStartDate__c, blng__EndDateTime__c = usageSummaryRec.blng__SummaryEndDate__c, blng__UnitOfMeasure__c = 'Members');                
                usageRecordsToInsert.add(usageRec); 
                System.debug('usageRecordsToInsert------------'+usageRecordsToInsert);                        
            }
            if(!usageRecordsToInsert.isEmpty())
                insert usageRecordsToInsert;
        }
    } 
}
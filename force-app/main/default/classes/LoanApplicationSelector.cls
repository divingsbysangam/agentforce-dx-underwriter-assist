/**
 * Reads Loan_Application__c records by application name (for example LA-0004).
 * Runs in user mode so the running user's object and field access is enforced.
 */
public inherited sharing class LoanApplicationSelector {

    /**
     * Returns loan applications keyed by Name for the given names.
     * @param applicationNames Application names such as LA-0004; blanks are ignored
     * @return Map of application name to record; empty when nothing matches
     */
    public static Map<String, Loan_Application__c> getByNames(Set<String> applicationNames) {
        Map<String, Loan_Application__c> applicationsByName = new Map<String, Loan_Application__c>();
        if (applicationNames == null || applicationNames.isEmpty()) {
            return applicationsByName;
        }
        for (Loan_Application__c application : [
            SELECT Id, Name, Loan_Type__c, Loan_Amount__c, Credit_Score__c, Debt_To_Income__c,
                   Missing_Documents__c, Risk_Rating__c, Status__c
            FROM Loan_Application__c
            WHERE Name IN :applicationNames
            WITH USER_MODE
            ORDER BY Name
            LIMIT 2000
        ]) {
            applicationsByName.put(application.Name.toUpperCase(), application);
        }
        return applicationsByName;
    }

    /**
     * Normalizes request names: trims and upper-cases, skipping blanks.
     * @param rawNames Names as typed by the user or the agent
     * @return Set of normalized names
     */
    public static Set<String> normalize(List<String> rawNames) {
        Set<String> names = new Set<String>();
        for (String rawName : rawNames ?? new List<String>()) {
            if (String.isNotBlank(rawName)) {
                names.add(rawName.trim().toUpperCase());
            }
        }
        return names;
    }
}

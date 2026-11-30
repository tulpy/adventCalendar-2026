#!/usr/bin/env python3
"""
Get Microsoft Graph tokens for Bicep Entitlement Management Extension
Retrieves TWO tokens with different scopes:
1. ENTITLEMENT_TOKEN: EntitlementManagement.ReadWrite.All
2. GROUP_USER_TOKEN: Group.ReadWrite.All + User.Read.All
Uses interactive browser authentication to satisfy Conditional Access policies
"""

import msal
import sys
import json

# Entra ID application configuration
# Using the well-known Microsoft Graph PowerShell client ID (works for delegated auth)
CLIENT_ID = "14d82eec-204b-4c2f-b7e8-296a70dab67e"  # Microsoft Graph PowerShell app
TENANT_ID = "common"  # Use "common" for multi-tenant or your specific tenant ID

# Define the two sets of scopes we need
ENTITLEMENT_SCOPES = ["https://graph.microsoft.com/EntitlementManagement.ReadWrite.All"]
GROUP_USER_SCOPES = [
    "https://graph.microsoft.com/Group.ReadWrite.All",
    "https://graph.microsoft.com/User.Read.All",
    "https://graph.microsoft.com/PrivilegedEligibilitySchedule.ReadWrite.AzureADGroup",
    "https://graph.microsoft.com/RoleManagementPolicy.ReadWrite.AzureADGroup"
]

def get_token_for_scopes(app, scopes, scope_name):
    """Get access token for specific scopes"""

    print(f"\n🔐 Authenticating for {scope_name}...")
    for scope in scopes:
        print(f"   • {scope}")

    # Try to get token from cache first
    accounts = app.get_accounts()
    result = None

    if accounts:
        print(f"\n   Found cached account: {accounts[0]['username']}")
        print("   Attempting silent authentication...")
        result = app.acquire_token_silent(scopes, account=accounts[0])

    if not result:
        print("\n🌐 Opening browser for interactive authentication...")
        print("   Please sign in and grant consent when prompted.")

        # Interactive authentication (opens browser)
        result = app.acquire_token_interactive(
            scopes=scopes,
            prompt="select_account"  # Force account selection
        )

    if "access_token" in result:
        token = result["access_token"]

        print(f"\n✅ {scope_name} token acquired successfully!")
        print(f"   Account: {result.get('account', {}).get('username', 'Unknown')}")
        print(f"   Token expires in: {result.get('expires_in', 'Unknown')} seconds")

        return token
    else:
        print(f"\n❌ Authentication failed for {scope_name}!")
        print(f"   Error: {result.get('error', 'Unknown error')}")
        print(f"   Description: {result.get('error_description', 'No description')}")
        return None

def main():
    """Get both required tokens"""

    print("=" * 70)
    print("🚀 Microsoft Graph Token Acquisition for Bicep Extension")
    print("=" * 70)

    # Create MSAL public client app
    app = msal.PublicClientApplication(
        CLIENT_ID,
        authority=f"https://login.microsoftonline.com/{TENANT_ID}"
    )

    # Get Entitlement Management token
    entitlement_token = get_token_for_scopes(app, ENTITLEMENT_SCOPES, "Entitlement Management")
    if not entitlement_token:
        sys.exit(1)

    # Get Group/User token
    group_user_token = get_token_for_scopes(app, GROUP_USER_SCOPES, "Group & User Management")
    if not group_user_token:
        sys.exit(1)

    # Print export commands
    print("\n" + "=" * 70)
    print("✅ SUCCESS! Both tokens acquired")
    print("=" * 70)
    
    print("\n💡 Copy and paste these commands to set environment variables:\n")
    print("📋 PowerShell (copy each line separately):")
    # Split tokens into manageable chunks to avoid line wrapping
    print(f'$env:ENTITLEMENT_TOKEN = "{entitlement_token}"')
    print(f'$env:GROUP_USER_TOKEN = "{group_user_token}"')
    
    print("\n📋 Or run this to set them directly:")
    print("python3 get_access_token.py | Select-String -Pattern '\\$env:' | ForEach-Object { Invoke-Expression $_ }")

    print("\n🚀 Then run your deployment:")
    print("   bicep local-deploy main.bicepparam")
    print("=" * 70)
    
    # Return tokens as a tuple for potential automation
    return (entitlement_token, group_user_token)

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n\n❌ Cancelled by user")
        sys.exit(1)
    except Exception as e:
        print(f"\n❌ Error: {e}")
        sys.exit(1)

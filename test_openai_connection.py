"""
Test script to verify Azure OpenAI connection and list available deployments
"""
import os
from dotenv import load_dotenv
from openai import AzureOpenAI
import sys

# Load environment variables
load_dotenv()

endpoint = os.getenv('AZURE_OPENAI_ENDPOINT')
api_key = os.getenv('AZURE_OPENAI_API_KEY')
deployment = os.getenv('AZURE_OPENAI_DEPLOYMENT')
api_version = os.getenv('AZURE_OPENAI_API_VERSION', '2024-08-01-preview')

print("=" * 60)
print("Azure OpenAI Connection Test")
print("=" * 60)
print(f"Endpoint: {endpoint}")
print(f"Deployment: {deployment}")
print(f"API Version: {api_version}")
print(f"API Key: {'*' * 20}...{api_key[-4:] if api_key else 'NOT SET'}")
print("=" * 60)

if not endpoint or not api_key or not deployment:
    print("\n❌ ERROR: Missing required environment variables!")
    print("Please check your .env file.")
    sys.exit(1)

try:
    # Initialize client
    client = AzureOpenAI(
        azure_endpoint=endpoint,
        api_key=api_key,
        api_version=api_version
    )
    
    print("\n✅ Client initialized successfully")
    
    # Try to make a simple completion request
    print("\nTesting connection with a simple query...")
    response = client.chat.completions.create(
        model=deployment,
        messages=[
            {"role": "user", "content": "Say 'Hello, connection successful!'"}
        ],
        max_tokens=50
    )
    
    print(f"\n✅ SUCCESS! Connection is working!")
    print(f"Response: {response.choices[0].message.content}")
    print("\nYour Azure OpenAI configuration is correct!")
    
except Exception as e:
    error_str = str(e)
    print(f"\n❌ ERROR: {error_str}")
    
    if "404" in error_str or "DeploymentNotFound" in error_str:
        print("\n🔍 Deployment not found. Possible issues:")
        print("  1. The deployment name 'NYP_demo' doesn't exist")
        print("  2. The deployment was just created (wait 5 minutes)")
        print("  3. The endpoint URL is incorrect")
        print("\n💡 Next steps:")
        print("  1. Go to https://ai.azure.com")
        print("  2. Navigate to your project")
        print("  3. Go to 'Deployments' section")
        print("  4. Check the exact deployment name")
        print("  5. Update AZURE_OPENAI_DEPLOYMENT in .env file")
        print("  6. Also verify the endpoint URL matches your project")
    elif "401" in error_str or "Unauthorized" in error_str:
        print("\n🔍 Authentication failed. Possible issues:")
        print("  1. The API key is incorrect or expired")
        print("  2. The API key doesn't have access to this deployment")
        print("\n💡 Next steps:")
        print("  1. Go to https://ai.azure.com")
        print("  2. Navigate to your project")
        print("  3. Go to 'Deployments' and select your deployment")
        print("  4. Copy the API key")
        print("  5. Update AZURE_OPENAI_API_KEY in .env file")
    else:
        print("\n🔍 Unexpected error. Check:")
        print("  1. Internet connection")
        print("  2. Azure service status")
        print("  3. Firewall/proxy settings")
    
    sys.exit(1)

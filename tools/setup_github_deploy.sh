#!/usr/bin/env bash
# À lancer une seule fois dans Google Cloud Shell (connecté au compte du projet).
# Autorise le dépôt GitHub cacahuetejimmy-dev/kokoon-bebe, et lui seul, à
# publier le site et les règles Firebase. Aucune clé n'est créée.
set -e
P=kokoon-bebe
N=68240870767
REPO=cacahuetejimmy-dev/kokoon-bebe
SA=github-deploy@$P.iam.gserviceaccount.com
gcloud config set project $P
gcloud services enable iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com cloudresourcemanager.googleapis.com firebasehosting.googleapis.com firebaserules.googleapis.com firestore.googleapis.com
gcloud iam service-accounts describe $SA >/dev/null 2>&1 || gcloud iam service-accounts create github-deploy --display-name="Publication depuis GitHub"
gcloud iam workload-identity-pools describe github --location=global >/dev/null 2>&1 || gcloud iam workload-identity-pools create github --location=global --display-name="GitHub"
gcloud iam workload-identity-pools providers describe kokoon --location=global --workload-identity-pool=github >/dev/null 2>&1 || gcloud iam workload-identity-pools providers create-oidc kokoon --location=global --workload-identity-pool=github --issuer-uri="https://token.actions.githubusercontent.com" --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" --attribute-condition="assertion.repository=='$REPO'"
gcloud iam service-accounts add-iam-policy-binding $SA --role=roles/iam.workloadIdentityUser --member="principalSet://iam.googleapis.com/projects/$N/locations/global/workloadIdentityPools/github/attribute.repository/$REPO" --quiet >/dev/null
for R in roles/firebasehosting.admin roles/firebaserules.admin roles/firebase.viewer roles/serviceusage.serviceUsageConsumer; do
  gcloud projects add-iam-policy-binding $P --member=serviceAccount:$SA --role=$R --condition=None --quiet >/dev/null
done
echo ""
echo "C'EST FAIT : GitHub peut publier Kokoon Bébé."

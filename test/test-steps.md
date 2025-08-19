# Test Steps for akv2k8s Private Registry Webhook Fix

1. Create the image pull secret:
   ```bash
   ./scripts/create-acr-secret.sh <acr-name> kube-system <sp-id> <sp-password>
   ```

2. Upgrade akv2k8s with the override values:
   ```bash
   ./scripts/upgrade-akv2k8s.sh kube-system
   ```

3. Deploy the test pod:
   ```bash
   kubectl apply -f test/test-private-image.yaml
   ```

4. Check the pod status:
   ```bash
   kubectl describe pod test-private-image
   ```

5. Check akv2k8s webhook logs for errors:
   ```bash
   kubectl logs -n kube-system -l app=akv2k8s-env-injector
   ```

6. If the pod starts and no UNAUTHORIZED errors appear in the logs, the fix is successful.


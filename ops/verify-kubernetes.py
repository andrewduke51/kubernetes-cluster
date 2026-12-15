import base64
import json
import os
import subprocess
import tempfile


def kubectl_json(kubeconfig, *args):
    command = ["kubectl", "--kubeconfig", kubeconfig, "--request-timeout=20s", *args, "-o", "json"]
    result = subprocess.run(command, capture_output=True, text=True, timeout=25)
    if result.returncode:
        raise SystemExit(f"Cluster verification failed while checking {args[-1]}.")
    return json.loads(result.stdout)


def main():
    encoded = os.environ.pop("KUBERNETES_KUBECONFIG_B64", "")
    if not encoded:
        raise SystemExit("Set KUBERNETES_KUBECONFIG_B64 in CircleCI project settings.")
    try:
        kubeconfig = base64.b64decode(encoded, validate=True)
    except ValueError:
        raise SystemExit("KUBERNETES_KUBECONFIG_B64 is invalid base64.") from None

    with tempfile.NamedTemporaryFile(prefix="uneat-kubeconfig-") as config:
        config.write(kubeconfig)
        config.flush()
        nodes = kubectl_json(config.name, "get", "nodes")["items"]
        ready = sum(
            any(condition["type"] == "Ready" and condition["status"] == "True"
                for condition in node["status"]["conditions"])
            for node in nodes
        )
        control_planes = sum(
            "node-role.kubernetes.io/control-plane" in node["metadata"].get("labels", {})
            for node in nodes
        )
        if len(nodes) != 3 or ready != 3 or control_planes != 1:
            raise SystemExit(f"Expected one control plane and two Ready workers. Ready nodes: {ready}/{len(nodes)}.")
        print(f"Nodes Ready: {ready}/{len(nodes)}")

        weave = kubectl_json(config.name, "-n", "kube-system", "get", "daemonset", "weave-net")["status"]
        if weave.get("numberReady") != ready or weave.get("desiredNumberScheduled") != ready:
            raise SystemExit("Weave Net is not ready on every node.")
        print(f"Weave Net Ready: {ready}/{ready}")

        coredns = kubectl_json(config.name, "-n", "kube-system", "get", "deployment", "coredns")
        replicas = coredns["spec"]["replicas"]
        if replicas < 1 or coredns["status"].get("availableReplicas") != replicas:
            raise SystemExit("CoreDNS replicas are not all available.")
        print(f"CoreDNS Ready: {replicas}/{replicas}")


if __name__ == "__main__":
    main()

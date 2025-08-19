package registry

import "testing"

func TestIsAllowedToCache(t *testing.T) {
	// TODO: Add test cases
}

func TestGetImageConfig(t *testing.T) {
	// TODO: Add test cases
}

func TestGetContainerRegistryRemoteOptions(t *testing.T) {
	// TODO: Add test cases
}

func TestRegistry_UsesDockerConfigJSON(t *testing.T) {
	dockerConfig := []byte(`{"auths":{"index.docker.io":{"auth":"dXNlcjpwYXNz"}}}`)
	reg := NewRegistry("default", nil, dockerConfig)
	if r, ok := reg.(*Registry); !ok || string(r.dockerConfigJSON) != string(dockerConfig) {
		t.Errorf("dockerConfigJSON was not set correctly on Registry")
	}
	// Here you would mock the registry call and assert that dockerConfig is used for auth.
	// ...test logic to verify authentication is used...
}

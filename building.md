# Building and running it

Fareline is four repositories, split by who works on them, as a real team would be.

| Repository | Who | What |
|---|---|---|
| [pilot-model](https://github.com/reasonr-lang/pilot-model) | product engineers | the model, its tests, demos and load tests |
| [pilot-integrations](https://github.com/reasonr-lang/pilot-integrations) | integration developers | `fareline-integrations`: the map (Photon, OSRM), Stripe, the PBX (FreeSWITCH), the dispatch robot |
| [pilot-ui](https://github.com/reasonr-lang/pilot-ui) | UI developers | the pilot's primitives in two catalogs, `antd` and `theya` |
| [pilot-platform](https://github.com/reasonr-lang/pilot-platform) | engine developers | the engine built with its adapters and pilot-geo, the image, the configurations, the deployment |

The other parts read the model by version (`MODEL` in their Makefiles) and never edit it; the model names the platform's image in `reasonr.yaml` and runs its tests in it.

## A product engineer's day

```sh
make tools                     # reasonr, and a reasonrd with the pilot's native modules
reasonr mod download           # the modules: authentication, pilot-geo
reasonr check && reasonr test  # every model, the tests on the platform's engine
reasonr dev                    # the platform's debug environment: PostgreSQL and the engine, the apps at :8080/ui/
```

A product engineer needs `reasonr` and Docker. When a feature lacks something, they order it: a primitive from pilot-ui, a system from pilot-integrations, an adapter from pilot-platform, each declared first in the model so the tests run on fakes and the automatic interface meanwhile.

## The platform

pilot-platform builds `fareline-engine` from a manifest: the engine, the stateless kind, PostgreSQL, Vault, its own analytics bus (a plugin of the contract alone) and pilot-geo's native modules, with pilot-ui's build inside the image. Its `engine.yaml` is production's: PostgreSQL, the bus, the integration service, the UI build, Keycloak's realms per company. Its Kubernetes manifests deploy the engine, the integration service and Keycloak.

## Releases

One version for every repository of the framework and the pilot. A release moves the framework first, then the model, then the parts that read it, each pinned to the others' tags.

## The roadmap

The pilot was the framework's item 13; its own roadmap is pilot-platform's `docs/roadmap.md`. Its stages delivered the contexts one by one, each with its tests, then the apps, the integrations, telephony, the showcase and the manual runs.

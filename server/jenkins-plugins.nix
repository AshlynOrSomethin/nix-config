# Declarative Jenkins plugins (suggested + maven-plugin + pipeline-maven + gradle)
# Resolved against Jenkins 2.580.3 Update Center with all required transitive dependencies.
{ fetchurl }:

let
  mkPlugin = { name, version, url, hash }:
    fetchurl {
      name = "${name}-${version}.jpi";
      inherit url hash;
    };
in
{
  "ant" = mkPlugin {
    name = "ant";
    version = "536.vd42b_474b_74b_f";
    url = "https://updates.jenkins.io/download/plugins/ant/536.vd42b_474b_74b_f/ant.hpi";
    hash = "sha256-fcN2qD+/FHeXvU2FUt80heBA3ZDJXlLJioOVzrlzsKs=";
  };
  "antisamy-markup-formatter" = mkPlugin {
    name = "antisamy-markup-formatter";
    version = "173.v680e3a_b_69ff3";
    url = "https://updates.jenkins.io/download/plugins/antisamy-markup-formatter/173.v680e3a_b_69ff3/antisamy-markup-formatter.hpi";
    hash = "sha256-KbR2V5fybERXSicy3fnX2Y6gKDKVNSSX3Z7vhK7QEC8=";
  };
  "apache-httpcomponents-client-4-api" = mkPlugin {
    name = "apache-httpcomponents-client-4-api";
    version = "4.5.14-269.vfa_2321039a_83";
    url = "https://updates.jenkins.io/download/plugins/apache-httpcomponents-client-4-api/4.5.14-269.vfa_2321039a_83/apache-httpcomponents-client-4-api.hpi";
    hash = "sha256-zqL2HMcokLli/Ut2fDF3jGyzABW0qHWLTCa2LlHKlTM=";
  };
  "asm-api" = mkPlugin {
    name = "asm-api";
    version = "9.11.1-226.vff833a_e4c58e";
    url = "https://updates.jenkins.io/download/plugins/asm-api/9.11.1-226.vff833a_e4c58e/asm-api.hpi";
    hash = "sha256-ujFf5ye+AxHNURUgWgmiq7VQtzKHzE7gevX372UC8fg=";
  };
  "auth-commons" = mkPlugin {
    name = "auth-commons";
    version = "4.v3a_81b_3693e3d";
    url = "https://updates.jenkins.io/download/plugins/auth-commons/4.v3a_81b_3693e3d/auth-commons.hpi";
    hash = "sha256-LL1R+Wo/XOKmQPUHFD3MCqcrFo0Sb6sqWisfo63OhfE=";
  };
  "bootstrap5-api" = mkPlugin {
    name = "bootstrap5-api";
    version = "5.3.9-1186.v532617620c70";
    url = "https://updates.jenkins.io/download/plugins/bootstrap5-api/5.3.9-1186.v532617620c70/bootstrap5-api.hpi";
    hash = "sha256-1HpmeCLdhKPD0E6SFmde/yU9gU/wUnLFLgYbDD0MuUc=";
  };
  "bouncycastle-api" = mkPlugin {
    name = "bouncycastle-api";
    version = "2.30.1.87-312.v7904f076cdfd";
    url = "https://updates.jenkins.io/download/plugins/bouncycastle-api/2.30.1.87-312.v7904f076cdfd/bouncycastle-api.hpi";
    hash = "sha256-S6lSlZMyBnDKqSXOOgzIJviMTAJsqCdBGTBxo3hu1kg=";
  };
  "branch-api" = mkPlugin {
    name = "branch-api";
    version = "2.1303.v9f3b_95dc329d";
    url = "https://updates.jenkins.io/download/plugins/branch-api/2.1303.v9f3b_95dc329d/branch-api.hpi";
    hash = "sha256-bs/D0zXOx5EAii0GypM8bMyX2xwUpK7lAwr/67l0guA=";
  };
  "build-timeout" = mkPlugin {
    name = "build-timeout";
    version = "1.41";
    url = "https://updates.jenkins.io/download/plugins/build-timeout/1.41/build-timeout.hpi";
    hash = "sha256-6BdR7yhFbEOy9bU2oI22OpYKiAcmFRV+zSy7GwchYF4=";
  };
  "caffeine-api" = mkPlugin {
    name = "caffeine-api";
    version = "3.3.1-214.v18eb_56b_34920";
    url = "https://updates.jenkins.io/download/plugins/caffeine-api/3.3.1-214.v18eb_56b_34920/caffeine-api.hpi";
    hash = "sha256-do7QV3TxLYW/js/11QnwN4ENE1nei0+xOFYk9vVHyQs=";
  };
  "checks-api" = mkPlugin {
    name = "checks-api";
    version = "441.v54e82638ca_71";
    url = "https://updates.jenkins.io/download/plugins/checks-api/441.v54e82638ca_71/checks-api.hpi";
    hash = "sha256-NAB3nlQQUheb9FcRPEOlBfWLUyJEuK7f33qHTrfScMU=";
  };
  "cloudbees-folder" = mkPlugin {
    name = "cloudbees-folder";
    version = "6.1107.v31f8955765c8";
    url = "https://updates.jenkins.io/download/plugins/cloudbees-folder/6.1107.v31f8955765c8/cloudbees-folder.hpi";
    hash = "sha256-5CCipvFeiy4W04x5pPL97KcM7C3/g16OozfzCFtyP0g=";
  };
  "commons-lang3-api" = mkPlugin {
    name = "commons-lang3-api";
    version = "3.21.0-122.v6a_ea_4fd34049";
    url = "https://updates.jenkins.io/download/plugins/commons-lang3-api/3.21.0-122.v6a_ea_4fd34049/commons-lang3-api.hpi";
    hash = "sha256-TWGU+NOz8raSZPBAP+WlGEYjakH042P2quRfgvd2Flc=";
  };
  "commons-text-api" = mkPlugin {
    name = "commons-text-api";
    version = "1.15.0-218.va_61573470393";
    url = "https://updates.jenkins.io/download/plugins/commons-text-api/1.15.0-218.va_61573470393/commons-text-api.hpi";
    hash = "sha256-riq9+VdpT0qjm5ugtTntq8OE89ondVGHnjT/si+xN2Q=";
  };
  "config-file-provider" = mkPlugin {
    name = "config-file-provider";
    version = "1016.v45ec4d9795b_c";
    url = "https://updates.jenkins.io/download/plugins/config-file-provider/1016.v45ec4d9795b_c/config-file-provider.hpi";
    hash = "sha256-T0S7nerQKzj/9PPLzQAgbgylKG8xdVTaQT9YDvzDdWU=";
  };
  "credentials" = mkPlugin {
    name = "credentials";
    version = "1527.v7e6fddefd489";
    url = "https://updates.jenkins.io/download/plugins/credentials/1527.v7e6fddefd489/credentials.hpi";
    hash = "sha256-Lb+w7ciRo2zeoL60/i89+mmo+qH9hm56eNCSS7RPQro=";
  };
  "credentials-binding" = mkPlugin {
    name = "credentials-binding";
    version = "728.v902a_273b_8947";
    url = "https://updates.jenkins.io/download/plugins/credentials-binding/728.v902a_273b_8947/credentials-binding.hpi";
    hash = "sha256-vX0aGH41yOK2YZzVDy+MXSiq/E74/Z3lcvss+kZPRm0=";
  };
  "dark-theme" = mkPlugin {
    name = "dark-theme";
    version = "722.v9246cf8e6c3b_";
    url = "https://updates.jenkins.io/download/plugins/dark-theme/722.v9246cf8e6c3b_/dark-theme.hpi";
    hash = "sha256-I42ekdwQRY8xEvCP/KujN18gA1WSkBtlsCkq+OAoKx0=";
  };
  "display-url-api" = mkPlugin {
    name = "display-url-api";
    version = "2.226.vff1391f4a_9c4";
    url = "https://updates.jenkins.io/download/plugins/display-url-api/2.226.vff1391f4a_9c4/display-url-api.hpi";
    hash = "sha256-6ev/bLiseu499MTF1HnLr3c3/Si3kbnQg0RYsFWGDrg=";
  };
  "durable-task" = mkPlugin {
    name = "durable-task";
    version = "693.v48cb_3a_dd448a_";
    url = "https://updates.jenkins.io/download/plugins/durable-task/693.v48cb_3a_dd448a_/durable-task.hpi";
    hash = "sha256-xFQlzagSCHlxGJiCRfB9Jk+BpCKdrvur43ge4uSBp9Q=";
  };
  "echarts-api" = mkPlugin {
    name = "echarts-api";
    version = "6.1.0-1400.va_e72464c2d40";
    url = "https://updates.jenkins.io/download/plugins/echarts-api/6.1.0-1400.va_e72464c2d40/echarts-api.hpi";
    hash = "sha256-OcdppYOiNJAgpkTflzzgGYMryYX8n1vJh7ndNulJTSQ=";
  };
  "eddsa-api" = mkPlugin {
    name = "eddsa-api";
    version = "0.3.0.1-29.v67e9a_1c969b_b_";
    url = "https://updates.jenkins.io/download/plugins/eddsa-api/0.3.0.1-29.v67e9a_1c969b_b_/eddsa-api.hpi";
    hash = "sha256-7a79dZvalG5cEjFBvJKLbApdnI9EtNA4kzU3buHRlqM=";
  };
  "email-ext" = mkPlugin {
    name = "email-ext";
    version = "2096.vb_ed60b_4f19a_5";
    url = "https://updates.jenkins.io/download/plugins/email-ext/2096.vb_ed60b_4f19a_5/email-ext.hpi";
    hash = "sha256-2NjmQPlOnoeGc4eHNL7yUyio6hddZ8NmNS6gCj+oAoU=";
  };
  "font-awesome-api" = mkPlugin {
    name = "font-awesome-api";
    version = "7.3.1-1013.v0835a_879ec6d";
    url = "https://updates.jenkins.io/download/plugins/font-awesome-api/7.3.1-1013.v0835a_879ec6d/font-awesome-api.hpi";
    hash = "sha256-fuOCxnhUX1/VsCLl27ddEpqX2ysBgPtC8X7c69/bv1o=";
  };
  "git" = mkPlugin {
    name = "git";
    version = "5.11.1";
    url = "https://updates.jenkins.io/download/plugins/git/5.11.1/git.hpi";
    hash = "sha256-udfXLZZ7vzXW1RIt5xu2wDDAFWDNPXLQv/MQrRxt9A0=";
  };
  "git-client" = mkPlugin {
    name = "git-client";
    version = "6.7.3";
    url = "https://updates.jenkins.io/download/plugins/git-client/6.7.3/git-client.hpi";
    hash = "sha256-FWWFu51aZjw1iPttB06eJrhdmT3tZ5SxbQPlEOghxiI=";
  };
  "github" = mkPlugin {
    name = "github";
    version = "1.48.0";
    url = "https://updates.jenkins.io/download/plugins/github/1.48.0/github.hpi";
    hash = "sha256-1rNE+m7YfRis2x8PbN9htDplDke9x3yOhXwp0Ch/lKE=";
  };
  "github-api" = mkPlugin {
    name = "github-api";
    version = "1.330-492.v3941a_032db_2a_";
    url = "https://updates.jenkins.io/download/plugins/github-api/1.330-492.v3941a_032db_2a_/github-api.hpi";
    hash = "sha256-H4FTQkEABrv8Za20oCe+kb+01+p0YNWawyePZ4GSYbo=";
  };
  "github-branch-source" = mkPlugin {
    name = "github-branch-source";
    version = "1989.v8b_98b_d4859b_7";
    url = "https://updates.jenkins.io/download/plugins/github-branch-source/1989.v8b_98b_d4859b_7/github-branch-source.hpi";
    hash = "sha256-lyPazZ+At4AgGenD27lhkTFxb9yXyjrGKK+NV7nkX7E=";
  };
  "gradle" = mkPlugin {
    name = "gradle";
    version = "2.22.1283.v53b_41fe4cb_d9";
    url = "https://updates.jenkins.io/download/plugins/gradle/2.22.1283.v53b_41fe4cb_d9/gradle.hpi";
    hash = "sha256-Z5zSE3XpEQY9m7k+ZskluycRXOZ2ONLseK2uIMDmyWc=";
  };
  "gson-api" = mkPlugin {
    name = "gson-api";
    version = "2.15.0-212.v085f60a_8093b_";
    url = "https://updates.jenkins.io/download/plugins/gson-api/2.15.0-212.v085f60a_8093b_/gson-api.hpi";
    hash = "sha256-2zkDVhkc0BC+zPn3dceLIGtaXRMtXCztpqSd+rgt1jE=";
  };
  "instance-identity" = mkPlugin {
    name = "instance-identity";
    version = "203.v15e81a_1b_7a_38";
    url = "https://updates.jenkins.io/download/plugins/instance-identity/203.v15e81a_1b_7a_38/instance-identity.hpi";
    hash = "sha256-3ysyBaYXckjxKylGUKYEBfZbos1QPKlZmy3LcsHeUBg=";
  };
  "ionicons-api" = mkPlugin {
    name = "ionicons-api";
    version = "113.ve4e1b_0b_09616";
    url = "https://updates.jenkins.io/download/plugins/ionicons-api/113.ve4e1b_0b_09616/ionicons-api.hpi";
    hash = "sha256-lpkZLS5GSkTgFSO46kmOT0Hv3qzbu+AMvotAAomqp10=";
  };
  "jackson-annotations2-api" = mkPlugin {
    name = "jackson-annotations2-api";
    version = "2.23-28.v3db_d0f5f2387";
    url = "https://updates.jenkins.io/download/plugins/jackson-annotations2-api/2.23-28.v3db_d0f5f2387/jackson-annotations2-api.hpi";
    hash = "sha256-eRz29TrdtaEbT8UOl33n04ZXlWs9B2qCswAOrmfCsyw=";
  };
  "jackson2-api" = mkPlugin {
    name = "jackson2-api";
    version = "2.22.4-449.v4ee9f4ec4123";
    url = "https://updates.jenkins.io/download/plugins/jackson2-api/2.22.4-449.v4ee9f4ec4123/jackson2-api.hpi";
    hash = "sha256-MzM4DvIRdTJHN5Lb3RwgbWjoosG1NMWlpI0fpZIFA64=";
  };
  "jackson3-api" = mkPlugin {
    name = "jackson3-api";
    version = "3.3.1-111.v6000059532de";
    url = "https://updates.jenkins.io/download/plugins/jackson3-api/3.3.1-111.v6000059532de/jackson3-api.hpi";
    hash = "sha256-fEMEsST/45B538xiwt+DNMa7bILXSmCYZNcWq/ZOG9w=";
  };
  "jakarta-activation-api" = mkPlugin {
    name = "jakarta-activation-api";
    version = "2.1.4-1";
    url = "https://updates.jenkins.io/download/plugins/jakarta-activation-api/2.1.4-1/jakarta-activation-api.hpi";
    hash = "sha256-5iKYNBdC8Us3QEU4e6ZBrYoZN2eTx2va/rtKBbUJlxI=";
  };
  "jakarta-mail-api" = mkPlugin {
    name = "jakarta-mail-api";
    version = "2.1.5-1";
    url = "https://updates.jenkins.io/download/plugins/jakarta-mail-api/2.1.5-1/jakarta-mail-api.hpi";
    hash = "sha256-JEc16oWlEzLAedI1pXE+cNOBC+piMyiUACrMOZFM4Rs=";
  };
  "jakarta-xml-bind-api" = mkPlugin {
    name = "jakarta-xml-bind-api";
    version = "4.0.9-19.v2b_a_5b_44d9a_1c";
    url = "https://updates.jenkins.io/download/plugins/jakarta-xml-bind-api/4.0.9-19.v2b_a_5b_44d9a_1c/jakarta-xml-bind-api.hpi";
    hash = "sha256-L1kieTZofsAPfqYrVQ56bpyGzaNCPzVn/+ZrvfI1/7U=";
  };
  "javadoc" = mkPlugin {
    name = "javadoc";
    version = "412.vfb_3b_0b_829063";
    url = "https://updates.jenkins.io/download/plugins/javadoc/412.vfb_3b_0b_829063/javadoc.hpi";
    hash = "sha256-BZVg+Xd5wXDgYJ1BSIgEW1dOyVOBYrzykXl9vxq8U+U=";
  };
  "javax-activation-api" = mkPlugin {
    name = "javax-activation-api";
    version = "1.2.0-8";
    url = "https://updates.jenkins.io/download/plugins/javax-activation-api/1.2.0-8/javax-activation-api.hpi";
    hash = "sha256-6W6IxS7fB7oA+0WybMQRp6lfo9RJGqoaXTZjdmWIBWA=";
  };
  "jaxb" = mkPlugin {
    name = "jaxb";
    version = "2.3.9-143.v5979df3304e6";
    url = "https://updates.jenkins.io/download/plugins/jaxb/2.3.9-143.v5979df3304e6/jaxb.hpi";
    hash = "sha256-ON30z122GlkQRBMML3zLK3qpq+vI/NimlT+NpVDQAu0=";
  };
  "jjwt-api" = mkPlugin {
    name = "jjwt-api";
    version = "0.13.0-141.vd58b_a_9592b_6c";
    url = "https://updates.jenkins.io/download/plugins/jjwt-api/0.13.0-141.vd58b_a_9592b_6c/jjwt-api.hpi";
    hash = "sha256-iZ0oER32yTuTJhbeXG4s+UpRRNL99rXQzN3zAUo329M=";
  };
  "joda-time-api" = mkPlugin {
    name = "joda-time-api";
    version = "2.15.2-217.veb_c26565f52f";
    url = "https://updates.jenkins.io/download/plugins/joda-time-api/2.15.2-217.veb_c26565f52f/joda-time-api.hpi";
    hash = "sha256-u2ReTrA+T2c/3py94QzEjANnfjVpoAtoHANVaG/I3T0=";
  };
  "jquery3-api" = mkPlugin {
    name = "jquery3-api";
    version = "3.8.0-763.vde263c2767db_";
    url = "https://updates.jenkins.io/download/plugins/jquery3-api/3.8.0-763.vde263c2767db_/jquery3-api.hpi";
    hash = "sha256-e/BIztSAmkQzen32ZARFt0wgjaxpUlmPggYEcwyWzgU=";
  };
  "jsch" = mkPlugin {
    name = "jsch";
    version = "2.28.9-115.v900409b_63eb_8";
    url = "https://updates.jenkins.io/download/plugins/jsch/2.28.9-115.v900409b_63eb_8/jsch.hpi";
    hash = "sha256-9KQuYDq/qKHA/apsAUlvRSyw51noLwPZP3AKGZbPblY=";
  };
  "json-api" = mkPlugin {
    name = "json-api";
    version = "20261213-235.v45ea_a_9ef118b_";
    url = "https://updates.jenkins.io/download/plugins/json-api/20261213-235.v45ea_a_9ef118b_/json-api.hpi";
    hash = "sha256-zFNRdL5twi93+6Nc5XxbkhVXGT1FJN6QUYV/DecjDSg=";
  };
  "json-path-api" = mkPlugin {
    name = "json-path-api";
    version = "3.0.0-236.v4298487c9d01";
    url = "https://updates.jenkins.io/download/plugins/json-path-api/3.0.0-236.v4298487c9d01/json-path-api.hpi";
    hash = "sha256-OwesvUZNhEl6RAiVMdgfcxqn2Lu5qRNn2whXq3MFwF4=";
  };
  "jsoup" = mkPlugin {
    name = "jsoup";
    version = "1.24.1-112.va_e71e68b_60f9";
    url = "https://updates.jenkins.io/download/plugins/jsoup/1.24.1-112.va_e71e68b_60f9/jsoup.hpi";
    hash = "sha256-GWOr0RaL7BAqs/Uerq1ia3HIlYnVkCFmPrRXkIqrUyc=";
  };
  "junit" = mkPlugin {
    name = "junit";
    version = "1458.1460.vd53b_087eeb_2c";
    url = "https://updates.jenkins.io/download/plugins/junit/1458.1460.vd53b_087eeb_2c/junit.hpi";
    hash = "sha256-2l7h31mlSfQc8hBqRQuoKlNvnuNWqq6SRPcX37wXnp4=";
  };
  "ldap" = mkPlugin {
    name = "ldap";
    version = "825.v2fca_37dd5b_cb_";
    url = "https://updates.jenkins.io/download/plugins/ldap/825.v2fca_37dd5b_cb_/ldap.hpi";
    hash = "sha256-qYOZGmrulhj+dWLvr/8ufHgV62jjMJLfc07yZKbVm40=";
  };
  "mailer" = mkPlugin {
    name = "mailer";
    version = "534.v1b_36f5864073";
    url = "https://updates.jenkins.io/download/plugins/mailer/534.v1b_36f5864073/mailer.hpi";
    hash = "sha256-VCamaj+HnSX8tLr/Z4ooQir7q/8izW5PD5mPxno9w/o=";
  };
  "matrix-auth" = mkPlugin {
    name = "matrix-auth";
    version = "3.3.1";
    url = "https://updates.jenkins.io/download/plugins/matrix-auth/3.3.1/matrix-auth.hpi";
    hash = "sha256-Qf2lYrjpBW/dU5vTzzABlAdJ3u0Snv5Fh6suXdVv/Ns=";
  };
  "matrix-project" = mkPlugin {
    name = "matrix-project";
    version = "954.v656d2cf610c4";
    url = "https://updates.jenkins.io/download/plugins/matrix-project/954.v656d2cf610c4/matrix-project.hpi";
    hash = "sha256-Cijx852KANT2E7K+Ozc5sQS+XYm2OwUE9yTNtjliFs0=";
  };
  "maven-plugin" = mkPlugin {
    name = "maven-plugin";
    version = "3.28";
    url = "https://updates.jenkins.io/download/plugins/maven-plugin/3.28/maven-plugin.hpi";
    hash = "sha256-Cx2UhunXQsdYo27KtVqHXhogCj36QNSnMxWwCoyANMA=";
  };
  "mina-sshd-api-common" = mkPlugin {
    name = "mina-sshd-api-common";
    version = "2.20.1-199.v8ce76b_c93542";
    url = "https://updates.jenkins.io/download/plugins/mina-sshd-api-common/2.20.1-199.v8ce76b_c93542/mina-sshd-api-common.hpi";
    hash = "sha256-2dsH/rHwW0byWVzvBtMWf5xjteQ/KmcsYemLKBcpFgY=";
  };
  "mina-sshd-api-core" = mkPlugin {
    name = "mina-sshd-api-core";
    version = "2.20.1-199.v8ce76b_c93542";
    url = "https://updates.jenkins.io/download/plugins/mina-sshd-api-core/2.20.1-199.v8ce76b_c93542/mina-sshd-api-core.hpi";
    hash = "sha256-tHx578DUNXFqbfbF4b3v5z49jujqiEhC4gPuNqxB9TI=";
  };
  "okhttp-api" = mkPlugin {
    name = "okhttp-api";
    version = "5.5.0-242.v1482d48d3ea_3";
    url = "https://updates.jenkins.io/download/plugins/okhttp-api/5.5.0-242.v1482d48d3ea_3/okhttp-api.hpi";
    hash = "sha256-2HADfUct1s/ctdi/bnAfCiQdaZHsi1rrje1q5uPmy8w=";
  };
  "oss-symbols-api" = mkPlugin {
    name = "oss-symbols-api";
    version = "477.v7197b_eb_3d8b_8";
    url = "https://updates.jenkins.io/download/plugins/oss-symbols-api/477.v7197b_eb_3d8b_8/oss-symbols-api.hpi";
    hash = "sha256-p7nZEqJxc1vlRQd4L07BI+NU6+1UEWIL4rNsRZfgk2E=";
  };
  "pipeline-build-step" = mkPlugin {
    name = "pipeline-build-step";
    version = "609.v509153b_3e9ed";
    url = "https://updates.jenkins.io/download/plugins/pipeline-build-step/609.v509153b_3e9ed/pipeline-build-step.hpi";
    hash = "sha256-diONGMgsGO7YNpb5vE82JBKAzBa6D21a6WLKQopcqGQ=";
  };
  "pipeline-github-lib" = mkPlugin {
    name = "pipeline-github-lib";
    version = "65.v203688e7727e";
    url = "https://updates.jenkins.io/download/plugins/pipeline-github-lib/65.v203688e7727e/pipeline-github-lib.hpi";
    hash = "sha256-xiF25hI79ORhGhlPwZGjw5/Vy2c9M4LMAi670tzN/i0=";
  };
  "pipeline-graph-view" = mkPlugin {
    name = "pipeline-graph-view";
    version = "1053.v9df19e6ceed2";
    url = "https://updates.jenkins.io/download/plugins/pipeline-graph-view/1053.v9df19e6ceed2/pipeline-graph-view.hpi";
    hash = "sha256-SpJlEQH7AuDbJBcCEe8bTMFLfTwg31Gi+mGAf3W/+P8=";
  };
  "pipeline-groovy-lib" = mkPlugin {
    name = "pipeline-groovy-lib";
    version = "822.vc95f70dea_db_7";
    url = "https://updates.jenkins.io/download/plugins/pipeline-groovy-lib/822.vc95f70dea_db_7/pipeline-groovy-lib.hpi";
    hash = "sha256-pjOCTaF+lf4qnwPo2VGncccKcp6Yf8UYdBRnI/O2NDs=";
  };
  "pipeline-input-step" = mkPlugin {
    name = "pipeline-input-step";
    version = "569.v0f8e151653c2";
    url = "https://updates.jenkins.io/download/plugins/pipeline-input-step/569.v0f8e151653c2/pipeline-input-step.hpi";
    hash = "sha256-NiYiG5dy4QqiQ7znJ0souVZp0/tRnV390WV/kkPjzg4=";
  };
  "pipeline-maven" = mkPlugin {
    name = "pipeline-maven";
    version = "1835.v2433f03c9e20";
    url = "https://updates.jenkins.io/download/plugins/pipeline-maven/1835.v2433f03c9e20/pipeline-maven.hpi";
    hash = "sha256-XytSVhI6RudrYIw0GFi3uGjdxeQQBM6XWTsK74vqAaE=";
  };
  "pipeline-maven-api" = mkPlugin {
    name = "pipeline-maven-api";
    version = "1835.v2433f03c9e20";
    url = "https://updates.jenkins.io/download/plugins/pipeline-maven-api/1835.v2433f03c9e20/pipeline-maven-api.hpi";
    hash = "sha256-P5TncL+6lUUzrT0fttKXN31OnC52Pf0Ynm+CDT5fQys=";
  };
  "pipeline-milestone-step" = mkPlugin {
    name = "pipeline-milestone-step";
    version = "152.v6e22b_8cfc66c";
    url = "https://updates.jenkins.io/download/plugins/pipeline-milestone-step/152.v6e22b_8cfc66c/pipeline-milestone-step.hpi";
    hash = "sha256-yzGHgJ4hnwG0IGjydwWKgYAz88/RTafsWchvAo/Dg4Y=";
  };
  "pipeline-model-api" = mkPlugin {
    name = "pipeline-model-api";
    version = "2.2296.vdf475b_647b_d8";
    url = "https://updates.jenkins.io/download/plugins/pipeline-model-api/2.2296.vdf475b_647b_d8/pipeline-model-api.hpi";
    hash = "sha256-W4+UVghxhCSvQY6LIkiofQQPCflWnPGvdkAn14HC/Us=";
  };
  "pipeline-model-definition" = mkPlugin {
    name = "pipeline-model-definition";
    version = "2.2296.vdf475b_647b_d8";
    url = "https://updates.jenkins.io/download/plugins/pipeline-model-definition/2.2296.vdf475b_647b_d8/pipeline-model-definition.hpi";
    hash = "sha256-FB6amzufZgFwOZchKggPu8xCVhL2aMpc0/4e+loQ/W4=";
  };
  "pipeline-model-extensions" = mkPlugin {
    name = "pipeline-model-extensions";
    version = "2.2296.vdf475b_647b_d8";
    url = "https://updates.jenkins.io/download/plugins/pipeline-model-extensions/2.2296.vdf475b_647b_d8/pipeline-model-extensions.hpi";
    hash = "sha256-DODVKZyZ97bdw9ZVgHctiay8dGujYMs4SNUll/JzOC0=";
  };
  "pipeline-stage-step" = mkPlugin {
    name = "pipeline-stage-step";
    version = "345.va_96187909426";
    url = "https://updates.jenkins.io/download/plugins/pipeline-stage-step/345.va_96187909426/pipeline-stage-step.hpi";
    hash = "sha256-LrpDOyjy38kFGeIzsUJkiQ+XuTt44lxmTVZgcUH82Us=";
  };
  "pipeline-stage-tags-metadata" = mkPlugin {
    name = "pipeline-stage-tags-metadata";
    version = "2.2296.vdf475b_647b_d8";
    url = "https://updates.jenkins.io/download/plugins/pipeline-stage-tags-metadata/2.2296.vdf475b_647b_d8/pipeline-stage-tags-metadata.hpi";
    hash = "sha256-leTkNaVVaSBJXiaQe8rnU/MBNtezGsjOHWsMW0DjpVk=";
  };
  "plain-credentials" = mkPlugin {
    name = "plain-credentials";
    version = "199.v9f8e1f741799";
    url = "https://updates.jenkins.io/download/plugins/plain-credentials/199.v9f8e1f741799/plain-credentials.hpi";
    hash = "sha256-teXjXPk607gYqYORbLzfP3hmaZQQpN+SPmopaOzDpEg=";
  };
  "plugin-util-api" = mkPlugin {
    name = "plugin-util-api";
    version = "7.1456.v5eea_17588b_b_4";
    url = "https://updates.jenkins.io/download/plugins/plugin-util-api/7.1456.v5eea_17588b_b_4/plugin-util-api.hpi";
    hash = "sha256-JT3iaoTl3yLtu1dItx/GoCKMy5Rg5g0HBZ6apQTpenA=";
  };
  "prism-api" = mkPlugin {
    name = "prism-api";
    version = "1.30.0-881.v4b_4e37b_95122";
    url = "https://updates.jenkins.io/download/plugins/prism-api/1.30.0-881.v4b_4e37b_95122/prism-api.hpi";
    hash = "sha256-LQcOxl9+zcUFI+bBc0U4gNwiPIVYn8AGGWUE4RXVfF8=";
  };
  "resource-disposer" = mkPlugin {
    name = "resource-disposer";
    version = "0.25";
    url = "https://updates.jenkins.io/download/plugins/resource-disposer/0.25/resource-disposer.hpi";
    hash = "sha256-J5TIccxHntN/0EqF/o1PSqf+4ceSnER8i4+iOVSOO/I=";
  };
  "scm-api" = mkPlugin {
    name = "scm-api";
    version = "732.v830c71a_cfed3";
    url = "https://updates.jenkins.io/download/plugins/scm-api/732.v830c71a_cfed3/scm-api.hpi";
    hash = "sha256-nSVMGaoMEIchOtNGDmatJzYAzWvl4zapwirUxEG/ujk=";
  };
  "script-security" = mkPlugin {
    name = "script-security";
    version = "1436.1438.v3dc5ef7d16f2";
    url = "https://updates.jenkins.io/download/plugins/script-security/1436.1438.v3dc5ef7d16f2/script-security.hpi";
    hash = "sha256-Fvg3ZC8rB/TZbF0AjTx7tBQbvHqblC4wbxTcyi7qEjM=";
  };
  "snakeyaml-api" = mkPlugin {
    name = "snakeyaml-api";
    version = "2.7-152.vc672728cf536";
    url = "https://updates.jenkins.io/download/plugins/snakeyaml-api/2.7-152.vc672728cf536/snakeyaml-api.hpi";
    hash = "sha256-v6WVooNjTI3WOqjRsDnPPT9S4JUgSAWPwLmkgmygZQg=";
  };
  "snakeyaml-engine-api" = mkPlugin {
    name = "snakeyaml-engine-api";
    version = "3.2-18.v885ed7ff698f";
    url = "https://updates.jenkins.io/download/plugins/snakeyaml-engine-api/3.2-18.v885ed7ff698f/snakeyaml-engine-api.hpi";
    hash = "sha256-icFMCsKBbB78GS3TM7SybZeuWNKrHUkui1L+ykBuIg4=";
  };
  "ssh-credentials" = mkPlugin {
    name = "ssh-credentials";
    version = "372.va_250881b_08cd";
    url = "https://updates.jenkins.io/download/plugins/ssh-credentials/372.va_250881b_08cd/ssh-credentials.hpi";
    hash = "sha256-e00DWwWzMQOPPfqZ3f7wyrus7ejwrSpsqWEfsIRBCKk=";
  };
  "ssh-slaves" = mkPlugin {
    name = "ssh-slaves";
    version = "3.1097.v868116049892";
    url = "https://updates.jenkins.io/download/plugins/ssh-slaves/3.1097.v868116049892/ssh-slaves.hpi";
    hash = "sha256-jWxJlqrSPIhZKKDQ3HQiAO2URzGJQ0qTgzuPDeMGWX8=";
  };
  "structs" = mkPlugin {
    name = "structs";
    version = "362.va_b_695ef4fdf9";
    url = "https://updates.jenkins.io/download/plugins/structs/362.va_b_695ef4fdf9/structs.hpi";
    hash = "sha256-oKXbRPLLCCqexlcsCINAUh8DP/+MNR/H66nvfwfbv40=";
  };
  "theme-manager" = mkPlugin {
    name = "theme-manager";
    version = "371.v8495c7d6a_944";
    url = "https://updates.jenkins.io/download/plugins/theme-manager/371.v8495c7d6a_944/theme-manager.hpi";
    hash = "sha256-w38Y9Hx1BhxKeDy7dZLGv0jknAGuDF2UmwkYjhb8y8M=";
  };
  "timestamper" = mkPlugin {
    name = "timestamper";
    version = "1042.v7996c05c9c96";
    url = "https://updates.jenkins.io/download/plugins/timestamper/1042.v7996c05c9c96/timestamper.hpi";
    hash = "sha256-U/ZA7dF02iJUpdP1qtJVt1RZMaDEh2efCPfwjxTOqQ4=";
  };
  "token-macro" = mkPlugin {
    name = "token-macro";
    version = "477.vd4f0dc3cb_cf1";
    url = "https://updates.jenkins.io/download/plugins/token-macro/477.vd4f0dc3cb_cf1/token-macro.hpi";
    hash = "sha256-75jke0Z1ceeWiSWs4cQNEQO67+Iw9dTPRCUHabe2tCs=";
  };
  "trilead-api" = mkPlugin {
    name = "trilead-api";
    version = "2.284.v1974ea_324382";
    url = "https://updates.jenkins.io/download/plugins/trilead-api/2.284.v1974ea_324382/trilead-api.hpi";
    hash = "sha256-gE0rqEHyxtXPyjVEUeR9QJxNOnG+G7p031UKvSgQ3+0=";
  };
  "variant" = mkPlugin {
    name = "variant";
    version = "88.ve669a_7ecb_e39";
    url = "https://updates.jenkins.io/download/plugins/variant/88.ve669a_7ecb_e39/variant.hpi";
    hash = "sha256-XUK9XuGYiYYFXG0hUVJchiOw3NiIms3ZUrPDRD23P28=";
  };
  "woodstox-core-api" = mkPlugin {
    name = "woodstox-core-api";
    version = "7.3.0-16.v017f30ed004c";
    url = "https://updates.jenkins.io/download/plugins/woodstox-core-api/7.3.0-16.v017f30ed004c/woodstox-core-api.hpi";
    hash = "sha256-/KDOfNGSdIM98ibNZ0bXHOQCW3hKgb1bhRJzD100qd8=";
  };
  "workflow-aggregator" = mkPlugin {
    name = "workflow-aggregator";
    version = "608.v67378e9d3db_1";
    url = "https://updates.jenkins.io/download/plugins/workflow-aggregator/608.v67378e9d3db_1/workflow-aggregator.hpi";
    hash = "sha256-e5QifBr6AbsmLBSRmtSjM0EvG1HZR8DyGQnsLa/zV9w=";
  };
  "workflow-api" = mkPlugin {
    name = "workflow-api";
    version = "1429.v7a_1b_efb_a_f7c5";
    url = "https://updates.jenkins.io/download/plugins/workflow-api/1429.v7a_1b_efb_a_f7c5/workflow-api.hpi";
    hash = "sha256-eQAcN8EX3CnNLeKxloTRnm/neqVDm2CbohEd5agd+fs=";
  };
  "workflow-basic-steps" = mkPlugin {
    name = "workflow-basic-steps";
    version = "1135.va_71e373564a_3";
    url = "https://updates.jenkins.io/download/plugins/workflow-basic-steps/1135.va_71e373564a_3/workflow-basic-steps.hpi";
    hash = "sha256-tREAF3K25JPva+EQHPjymuQbXkufuP9Pnb7PqX/3CyY=";
  };
  "workflow-cps" = mkPlugin {
    name = "workflow-cps";
    version = "4410.vb_cd9345ec5d5";
    url = "https://updates.jenkins.io/download/plugins/workflow-cps/4410.vb_cd9345ec5d5/workflow-cps.hpi";
    hash = "sha256-YU48/XgRKXwUorwQVJT0ZOCnFkiz30hTXgM/mnuDK5c=";
  };
  "workflow-durable-task-step" = mkPlugin {
    name = "workflow-durable-task-step";
    version = "1479.v56e587f413a_7";
    url = "https://updates.jenkins.io/download/plugins/workflow-durable-task-step/1479.v56e587f413a_7/workflow-durable-task-step.hpi";
    hash = "sha256-oPDxRkzjWS920PAHnOn8LUJyWU+ZW/PRp+3kzVAxRS4=";
  };
  "workflow-job" = mkPlugin {
    name = "workflow-job";
    version = "1624.ve973eb_34e031";
    url = "https://updates.jenkins.io/download/plugins/workflow-job/1624.ve973eb_34e031/workflow-job.hpi";
    hash = "sha256-f7274giNgPsf14BzMheeh5ocToX/CKfnuUW6nURw+7A=";
  };
  "workflow-multibranch" = mkPlugin {
    name = "workflow-multibranch";
    version = "842.v3a_b_59b_57b_e6e";
    url = "https://updates.jenkins.io/download/plugins/workflow-multibranch/842.v3a_b_59b_57b_e6e/workflow-multibranch.hpi";
    hash = "sha256-ryav2Ttdcw0gPY9Y0eEEcSrRp93PaDeIbTJyscAFfkY=";
  };
  "workflow-scm-step" = mkPlugin {
    name = "workflow-scm-step";
    version = "487.v41313a_96b_65d";
    url = "https://updates.jenkins.io/download/plugins/workflow-scm-step/487.v41313a_96b_65d/workflow-scm-step.hpi";
    hash = "sha256-Uy/CR8uoOEXfPH/Mqr/Dyx9jdymxRSEXKLy5dKOmdVI=";
  };
  "workflow-step-api" = mkPlugin {
    name = "workflow-step-api";
    version = "741.v5263d8b_93a_2b_";
    url = "https://updates.jenkins.io/download/plugins/workflow-step-api/741.v5263d8b_93a_2b_/workflow-step-api.hpi";
    hash = "sha256-dG4bKzuyPVTcKHKLf+W3FaHt/PUTITkAMvRXsoAFw5M=";
  };
  "workflow-support" = mkPlugin {
    name = "workflow-support";
    version = "1035.v6a_23b_e298a_5d";
    url = "https://updates.jenkins.io/download/plugins/workflow-support/1035.v6a_23b_e298a_5d/workflow-support.hpi";
    hash = "sha256-nihPPMHpeoOZan2xwmQARFgbolQq4UU/SlvPvXuUCjc=";
  };
  "ws-cleanup" = mkPlugin {
    name = "ws-cleanup";
    version = "0.49";
    url = "https://updates.jenkins.io/download/plugins/ws-cleanup/0.49/ws-cleanup.hpi";
    hash = "sha256-O/X7xLby9er4v017AlQlc+pTejo4Ajo9U80kUg2+zQU=";
  };
}

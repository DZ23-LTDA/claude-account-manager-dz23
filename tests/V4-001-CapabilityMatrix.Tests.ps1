BeforeAll {
    . (Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\InferenceCapabilityMatrix.ps1')
}

Describe 'V4-001 capability matrix truth boundary' {
    It 'keeps an untested provider explicit and without parity percentage' {
        $matrix = New-InferenceCapabilityMatrix
        $entry = Add-InferenceCapability -Matrix $matrix -Provider 'Ollama' -Model 'fixture' -ModelVersion 'unknown' -ClaudeVersion 'unknown' -Environment 'local-fixture' -Feature 'tool-calling' -Classification 'NOT_TESTED'
        $entry.classification | Should -Be 'NOT_TESTED'
        $entry.parityPercent | Should -Be $null
        (Test-InferenceCapabilityMatrix $matrix).valid | Should -BeTrue
    }

    It 'requires evidence before promoting an adapted capability' {
        $matrix = New-InferenceCapabilityMatrix
        { Add-InferenceCapability -Matrix $matrix -Provider 'fixture' -Model 'x' -ModelVersion '1' -ClaudeVersion '2.5' -Environment 'fixture' -Feature 'streaming' -Classification 'ADAPTED' } | Should -Throw
    }

    It 'records measured capability with bounded parity and validates it' {
        $matrix = New-InferenceCapabilityMatrix
        $entry = Add-InferenceCapability -Matrix $matrix -Provider 'fixture' -Model 'x' -ModelVersion '1' -ClaudeVersion '2.5' -Environment 'authorized-test' -Feature 'files' -Classification 'ADAPTED' -Evidence 'fixture-comparison-report.json' -Result 'pass' -ParityPercent 80 -Runs 20 -Successes 16 -BaselineRef 'claude-baseline-1'
        $entry.parityPercent | Should -Be 80
        (Test-InferenceCapabilityMatrix $matrix).valid | Should -BeTrue
    }

    It 'rejects impossible percentages' {
        $matrix = New-InferenceCapabilityMatrix
        { Add-InferenceCapability -Matrix $matrix -Provider 'fixture' -Model 'x' -ModelVersion '1' -ClaudeVersion '2.5' -Environment 'fixture' -Feature 'chat' -Classification 'ADAPTED' -Evidence 'report' -ParityPercent 101 } | Should -Throw
    }

    It 'keeps cause, quality sample and baseline separate' {
        $matrix = New-InferenceCapabilityMatrix
        $entry = Add-InferenceCapability -Matrix $matrix -Provider 'fixture' -Model 'x' -ModelVersion '1' -ClaudeVersion '2.5' -Environment 'authorized-test' -Feature 'chat' -Classification 'PARTIAL' -Evidence 'report' -Cause 'model-quality' -Runs 20 -Successes 17 -HumanInterventions 1 -BaselineRef 'claude-baseline-1' -RequirementType 'M'
        $entry.cause | Should -Be 'model-quality'
        $entry.runs | Should -Be 20
        $entry.parityPercent | Should -Be $null
    }

    It 'rejects a sample whose successes exceed runs' {
        $matrix = New-InferenceCapabilityMatrix
        { Add-InferenceCapability -Matrix $matrix -Provider 'fixture' -Model 'x' -ModelVersion '1' -ClaudeVersion '2.5' -Environment 'authorized-test' -Feature 'chat' -Classification 'PARTIAL' -Evidence 'report' -Runs 10 -Successes 11 -BaselineRef 'baseline' } | Should -Throw
    }

    It 'rejects invalid serialized matrix fields' {
        $matrix = [pscustomobject]@{
            schema='dz23-inference-capability/v1'
            entries=@([pscustomobject]@{ feature='chat'; classification='PARTIAL'; evidence='report'; parityPercent=999; runs=0; successes=1; evidenceSha256='bad'; cause='unknown'; requirementType='Z' })
        }
        $check = Test-InferenceCapabilityMatrix -Matrix $matrix
        $check.valid | Should -BeFalse
        $check.errors.Count | Should -BeGreaterThan 2
    }

    It 'rejects unverified parity, missing required fields and duplicate cells' {
        $matrix = [pscustomobject]@{
            schema='dz23-inference-capability/v1'
            entries=@(
                [pscustomobject]@{ provider='p'; model='m'; modelVersion='1'; claudeVersion='2'; environment='e'; feature='chat'; classification='NOT_TESTED'; parityPercent=50 },
                [pscustomobject]@{ provider='p'; model='m'; modelVersion='1'; claudeVersion='2'; environment='e'; feature='chat'; classification='NOT_TESTED' },
                [pscustomobject]@{ provider=''; model='m'; modelVersion='1'; claudeVersion='2'; environment='e'; feature='files'; classification='NOT_TESTED' }
            )
        }
        $check = Test-InferenceCapabilityMatrix -Matrix $matrix
        $check.valid | Should -BeFalse
        ($check.errors -join '|') | Should -Match 'parity-unverified|duplicate|required:provider'
    }
}
